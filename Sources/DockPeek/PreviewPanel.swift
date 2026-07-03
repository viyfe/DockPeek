import AppKit

/// 悬浮预览窗口。关键点：non-activating + floating，绝不抢焦点、绝不进 dock。
final class PreviewPanel {

    private let panel: NSPanel
    private let imageView: NSImageView

    init() {
        imageView = NSImageView()
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.wantsLayer = true
        imageView.layer?.cornerRadius = CGFloat(Settings.shared.cornerRadius)
        imageView.layer?.masksToBounds = true

        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 240),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: true
        )
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true               // 鼠标穿透，不干扰用户
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = imageView
    }

    /// 在某个 dock 图标正上方显示预览。iconRect 是图标的屏幕坐标。
    func show(image: CGImage, anchoredAbove iconRect: CGRect) {
        let nsImage = NSImage(cgImage: image, size: .zero)
        imageView.image = nsImage

        // 圆角每次同步设置，用户改了即时生效。
        imageView.layer?.cornerRadius = CGFloat(Settings.shared.cornerRadius)

        // 按画面宽高比定窗口大小，宽度来自设置。
        let aspect = CGFloat(image.height) / CGFloat(image.width)
        let w = CGFloat(Settings.shared.previewWidth)
        let h = min(max(w * aspect, 120), 480)

        // dock 图标坐标是 AX 坐标（左上原点），转成 AppKit 屏幕坐标（左下原点）。
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(iconRect.origin) }) ?? NSScreen.main else { return }
        let flippedY = screen.frame.maxY - iconRect.maxY
        let x = iconRect.midX - w / 2
        let y = flippedY + iconRect.height + 12   // 浮在图标上方 12pt

        panel.setFrame(NSRect(x: x, y: y, width: w, height: h), display: true)
        if !panel.isVisible {
            panel.alphaValue = 0
            panel.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.12
                panel.animator().alphaValue = 1
            }
        }
    }

    func hide() {
        guard panel.isVisible else { return }
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.1
            panel.animator().alphaValue = 0
        } completionHandler: { [weak self] in
            self?.panel.orderOut(nil)
        }
    }
}
