import Cocoa
import ApplicationServices

/// 读取 Dock 进程的 Accessibility 树，拿到每个图标的标题和屏幕坐标。
/// 这是整个工具最难的一环：Dock 不暴露 hover 事件，我们只能自己读 AX 树 + 命中测试。
struct DockItem {
    let title: String          // 图标标题，通常是 app 名
    let frame: CGRect          // 屏幕坐标系下的矩形（左上原点）
}

final class DockObserver {
    private var dockApp: AXUIElement?
    private var dockPID: pid_t = 0

    /// 缓存的图标列表。AX 树读取不便宜，所以按需刷新而不是每帧都读。
    private(set) var items: [DockItem] = []
    private var lastRefresh: TimeInterval = 0

    init() {
        locateDock()
    }

    private func locateDock() {
        guard let dock = NSRunningApplication.runningApplications(
            withBundleIdentifier: "com.apple.dock"
        ).first else {
            return
        }
        dockPID = dock.processIdentifier
        dockApp = AXUIElementCreateApplication(dockPID)
    }

    /// 刷新图标列表。最多每 1 秒读一次 AX 树（图标布局不会高频变化）。
    func refreshIfNeeded() {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastRefresh > 1.0 else { return }
        lastRefresh = now
        refresh()
    }

    func refresh() {
        guard let dockApp else {
            locateDock()
            return
        }

        // Dock 的结构：Application -> children(list) -> 每个 AXDockItem
        guard let list = firstChildList(of: dockApp) else { return }

        var children: CFTypeRef?
        guard AXUIElementCopyAttributeValue(list, kAXChildrenAttribute as CFString, &children) == .success,
              let elements = children as? [AXUIElement] else {
            return
        }

        var result: [DockItem] = []
        for el in elements {
            guard let frame = frame(of: el) else { continue }
            let title = stringAttr(el, kAXTitleAttribute) ?? ""
            result.append(DockItem(title: title, frame: frame))
        }
        items = result
    }

    /// 命中测试：光标落在哪个图标上？返回该图标标题。
    func itemAt(point: CGPoint) -> DockItem? {
        for item in items where item.frame.contains(point) {
            return item
        }
        return nil
    }

    // MARK: - AX helpers

    private func firstChildList(of app: AXUIElement) -> AXUIElement? {
        var children: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXChildrenAttribute as CFString, &children) == .success,
              let kids = children as? [AXUIElement] else {
            return nil
        }
        // Dock 顶层通常只有一个 AXList，里面才是图标
        for kid in kids {
            if let role = stringAttr(kid, kAXRoleAttribute), role == (kAXListRole as String) {
                return kid
            }
        }
        return kids.first
    }

    private func frame(of el: AXUIElement) -> CGRect? {
        var posVal: CFTypeRef?
        var sizeVal: CFTypeRef?
        guard AXUIElementCopyAttributeValue(el, kAXPositionAttribute as CFString, &posVal) == .success,
              AXUIElementCopyAttributeValue(el, kAXSizeAttribute as CFString, &sizeVal) == .success else {
            return nil
        }
        var pos = CGPoint.zero
        var size = CGSize.zero
        AXValueGetValue(posVal as! AXValue, .cgPoint, &pos)
        AXValueGetValue(sizeVal as! AXValue, .cgSize, &size)
        guard size.width > 0, size.height > 0 else { return nil }
        return CGRect(origin: pos, size: size)
    }

    private func stringAttr(_ el: AXUIElement, _ attr: String) -> String? {
        var val: CFTypeRef?
        guard AXUIElementCopyAttributeValue(el, attr as CFString, &val) == .success else {
            return nil
        }
        return val as? String
    }
}
