import AppKit

/// 多窗口平铺预览面板。显示一个 app 的多个窗口，水平平铺。
final class MultiPreviewPanel {

    private let panel: NSPanel
    private let stackView: NSStackView
    private var imageViews: [NSImageView] = []

    init() {
        stackView = NSStackView()
        stackView.orientation = .horizontal
        stackView.spacing = 12
        stackView.distribution = .fillEqually
        stackView.alignment = .centerY

        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 800, height: 240),
            styleMask: [.nonactivatingPanel, .borderless],
            backing: .buffered,
            defer: true
        )
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = stackView
    }

    /// 显示多个窗口的预览。images 按层级顺序排列（最前面的窗口在第一个）。
    func show(images: [CGImage], anchoredAbove iconRect: CGRect) {
        // 清掉旧的 imageView
        stackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        imageViews.removeAll()

        guard !images.isEmpty else {
            hide()
            return
        }

        // 为每个窗口创建一个 imageView
        for cgImage in images {
            let iv = NSImageView()
            iv.imageScaling = .scaleProportionallyUpOrDown
            iv.wantsLayer = true
            iv.layer?.cornerRadius = CGFloat(Settings.shared.cornerRadius)
            iv.layer?.masksToBounds = true
            iv.layer?.borderWidth = 1
            iv.layer?.borderColor = NSColor.separatorColor.cgColor
            iv.image = NSImage(cgImage: cgImage, size: .zero)
            stackView.addArrangedSubview(iv)
            imageViews.append(iv)
        }

        // 计算面板尺寸：每个窗口最多 180pt 宽，总宽度 = count * 180 + spacing
        let count = images.count
        let itemWidth: CGFloat = 180
        let totalWidth = CGFloat(count) * itemWidth + CGFloat(count - 1) * stackView.spacing
        let panelHeight: CGFloat = 240

        // 定位：浮在图标正上方，居中对齐
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(iconRect.origin) }) ?? NSScreen.main else { return }
        let flippedY = screen.frame.maxY - iconRect.maxY
        let x = iconRect.midX - totalWidth / 2
        let y = flippedY + iconRect.height + 12

        panel.setFrame(NSRect(x: x, y: y, width: totalWidth, height: panelHeight), display: true)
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
