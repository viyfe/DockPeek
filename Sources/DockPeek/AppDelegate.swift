import Cocoa

/// 粘合层：轮询鼠标 → 命中测试找悬停的图标 → 匹配运行中的 app → 起流 → 喂给预览面板。
@available(macOS 12.3, *)
final class AppDelegate: NSObject, NSApplicationDelegate {

    private let dock = DockObserver()
    private let panel = PreviewPanel()
    private let multiPanel = MultiPreviewPanel()
    private var capturer: WindowCapturer?
    private var statusBar: StatusBarController?

    private var timer: Timer?

    /// 当前正在预览的图标标题。用来判断”鼠标是否还停在同一个图标上”，避免重复起流。
    private var currentTitle: String?
    private var currentIconRect: CGRect?

    /// 悬停触发延迟：鼠标停在新图标上，等这么久没离开才真正起流。
    /// 防止快速扫过 dock 时给每个图标都起一遍流。
    private var pendingItem: DockItem?
    private var triggerWorkItem: DispatchWorkItem?

    /// 离开图标后延迟隐藏，给鼠标移到预览窗口的余地（虽然现在穿透，但留个缓冲手感更稳）。
    private var hideWorkItem: DispatchWorkItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 同步开机自启动状态
        LaunchAtLoginManager.shared.syncOnLaunch()

        // 状态栏入口先建，哪怕权限没就绪，用户也能看到菜单、开设置、退出。
        let bar = StatusBarController()
        bar.onToggleEnabled = { [weak self] enabled in
            self?.applyEnabled(enabled)
        }
        statusBar = bar

        guard ensurePermissions() else {
            NSLog("[DockPeek] 权限未就绪，去『系统设置 → 隐私与安全性』里给『辅助功能』和『屏幕录制』授权后重启本程序。")
            return
        }
        if Settings.shared.enabled {
            startPolling()
        }
        NSLog("[DockPeek] 已启动，把鼠标移到 dock 图标上试试。")
    }

    // MARK: - 开关

    /// 响应菜单栏总开关：开则起轮询，关则停轮询并清掉当前预览。
    private func applyEnabled(_ enabled: Bool) {
        if enabled {
            guard ensurePermissions() else { return }
            startPolling()
        } else {
            stopPolling()
            triggerWorkItem?.cancel()
            teardownCapture()
            panel.hide()
            multiPanel.hide()
            currentTitle = nil
            currentIconRect = nil
        }
    }

    // MARK: - 权限

    private func ensurePermissions() -> Bool {
        // 辅助功能：弹系统授权提示。
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        let axOK = AXIsProcessTrustedWithOptions(opts)
        // 屏幕录制：第一次 SCShareableContent 调用会触发系统授权弹窗，这里不单独探测，
        // 交给 WindowCapturer 首次 start 时触发。axOK 是硬门槛。
        return axOK
    }

    // MARK: - 轮询

    private func startPolling() {
        guard timer == nil else { return }
        // 60ms 轮询。鼠标静止时命中测试极廉价；只有真正悬停才会起流。
        let t = Timer(timeInterval: 0.06, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func stopPolling() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        dock.refreshIfNeeded()

        // NSEvent.mouseLocation 是 AppKit 坐标（左下原点）。
        // DockObserver 存的是 AX 坐标（左上原点）。命中测试前翻转 Y。
        let mouse = NSEvent.mouseLocation
        guard let primary = NSScreen.screens.first else { return }
        let axPoint = CGPoint(x: mouse.x, y: primary.frame.maxY - mouse.y)

        guard let item = dock.itemAt(point: axPoint) else {
            // 鼠标离开所有图标：取消等待触发，并调度隐藏。
            triggerWorkItem?.cancel()
            pendingItem = nil
            scheduleHide()
            return
        }

        // 还停在同一个图标上：什么都不做，流继续吐帧。
        if item.title == currentTitle {
            hideWorkItem?.cancel()
            return
        }

        // 鼠标进入了一个新图标：
        // 如果 pendingItem 已经是它，说明等待触发中，不重复调度。
        if pendingItem?.title == item.title {
            return
        }

        // 否则是全新的图标：取消旧的等待，开始新的延迟触发。
        triggerWorkItem?.cancel()
        pendingItem = item
        let work = DispatchWorkItem { [weak self] in
            self?.switchPreview(to: item)
        }
        triggerWorkItem = work
        let delay = Settings.shared.hoverDelay
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func switchPreview(to item: DockItem) {
        hideWorkItem?.cancel()

        // 把图标标题匹配到运行中的 app，拿 pid。
        guard let pid = matchRunningApp(title: item.title) else {
            // 没在运行（或匹配失败）：清掉当前预览。
            teardownCapture()
            panel.hide()
            multiPanel.hide()
            currentTitle = nil
            return
        }

        currentTitle = item.title
        currentIconRect = item.frame

        // 停掉旧流，起新流。
        teardownCapture()
        let cap = WindowCapturer()
        let multiMode = Settings.shared.multiWindowMode

        if multiMode {
            // 多窗口模式：平铺显示所有窗口
            cap.onMultiFrame = { [weak self] images in
                guard let self, let rect = self.currentIconRect else { return }
                self.panel.hide()
                self.multiPanel.show(images: images, anchoredAbove: rect)
            }
            cap.start(forPID: pid, multiWindow: true)
        } else {
            // 单窗口模式：只显示最前面的窗口
            cap.onFrame = { [weak self] cgImage in
                guard let self, let rect = self.currentIconRect else { return }
                self.multiPanel.hide()
                self.panel.show(image: cgImage, anchoredAbove: rect)
            }
            cap.start(forPID: pid, multiWindow: false)
        }
        capturer = cap
    }

    /// 用图标标题匹配 NSWorkspace 里运行中的 app。
    private func matchRunningApp(title: String) -> pid_t? {
        guard !title.isEmpty else { return nil }
        let apps = NSWorkspace.shared.runningApplications
        // 优先精确匹配 localizedName，再退回包含匹配。
        if let exact = apps.first(where: { $0.localizedName == title }) {
            return exact.processIdentifier
        }
        if let fuzzy = apps.first(where: {
            guard let name = $0.localizedName else { return false }
            return name.contains(title) || title.contains(name)
        }) {
            return fuzzy.processIdentifier
        }
        return nil
    }

    private func scheduleHide() {
        guard currentTitle != nil else { return }
        guard hideWorkItem == nil || hideWorkItem!.isCancelled else { return }
        let work = DispatchWorkItem { [weak self] in
            self?.teardownCapture()
            self?.panel.hide()
            self?.multiPanel.hide()
            self?.currentTitle = nil
            self?.currentIconRect = nil
        }
        hideWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: work)
    }

    private func teardownCapture() {
        capturer?.stop()
        capturer = nil
    }
}
