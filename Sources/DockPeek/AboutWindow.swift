import SwiftUI
import AppKit

/// 关于窗口：app 图标、名称、版本、一句话介绍、技术栈、权限说明。
@available(macOS 12.3, *)
final class AboutWindow {
    private var window: NSWindow?

    func show() {
        if window == nil {
            let hosting = NSHostingController(rootView: AboutView())
            let win = NSWindow(contentViewController: hosting)
            win.title = "关于 DockPeek"
            win.styleMask = [.titled, .closable]
            win.setContentSize(NSSize(width: 360, height: 380))
            win.isReleasedWhenClosed = false
            win.center()
            window = win
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

@available(macOS 12.3, *)
struct AboutView: View {
    private var appIcon: NSImage {
        NSApp.applicationIconImage ?? NSImage(named: NSImage.applicationIconName) ?? NSImage()
    }

    var body: some View {
        VStack(spacing: 14) {
            Image(nsImage: appIcon)
                .resizable()
                .frame(width: 96, height: 96)

            VStack(spacing: 4) {
                Text("DockPeek")
                    .font(.system(size: 22, weight: .semibold))
                Text("版本 \(AppInfo.version) (\(AppInfo.build))")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Text("把鼠标悬停到 Dock 图标上，实时预览那个 app 的窗口内容。")
                .font(.callout)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)

            Divider().padding(.horizontal, 40)

            VStack(alignment: .leading, spacing: 6) {
                Label("ScreenCaptureKit 实时流，30fps", systemImage: "video.fill")
                Label("悬停才捕获，离开即停，占用极低", systemImage: "bolt.fill")
                Label("Swift + SwiftUI + AppKit", systemImage: "swift")
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            Spacer(minLength: 0)

            Text("需要『辅助功能』与『屏幕录制』权限")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.top, 28)
        .padding(.bottom, 18)
        .frame(width: 360, height: 380)
    }
}

enum AppInfo {
    static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
            ?? Bundle.main.infoDictionary?["CFBundleVersion"] as? String
            ?? "0.1"
    }
    static var build: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}
