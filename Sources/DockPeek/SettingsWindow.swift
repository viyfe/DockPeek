import AppKit
import SwiftUI

/// 设置窗口。把原型里硬编码的参数（帧率、预览宽度、悬停延迟）暴露给用户。
@available(macOS 12.3, *)
final class SettingsWindow {

    private var window: NSWindow?

    func show() {
        if window == nil {
            let hosting = NSHostingController(rootView: SettingsView())
            let win = NSWindow(contentViewController: hosting)
            win.title = "DockPeek 设置"
            win.styleMask = [.titled, .closable]
            win.setContentSize(NSSize(width: 420, height: 360))
            win.isReleasedWhenClosed = false
            win.center()
            window = win
        }
        // accessory app 弹窗需要临时提为 regular 才能拿到键盘焦点。
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

@available(macOS 12.3, *)
struct SettingsView: View {
    @ObservedObject private var settings = Settings.shared

    var body: some View {
        Form {
            Section("行为") {
                Toggle("启用预览", isOn: $settings.enabled)

                Toggle("开机自动启动", isOn: Binding(
                    get: { settings.launchAtLogin },
                    set: { newValue in
                        settings.launchAtLogin = newValue
                        LaunchAtLoginManager.shared.setEnabled(newValue)
                    }
                ))

                VStack(alignment: .leading, spacing: 4) {
                    Text("悬停触发延迟：\(Int(settings.hoverDelay * 1000)) ms")
                    Slider(value: $settings.hoverDelay, in: 0...0.5, step: 0.05)
                    Text("鼠标停在图标上多久后开始预览。设 0 即时触发。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("画面") {
                Toggle("多窗口平铺模式", isOn: $settings.multiWindowMode)
                Text("开启后，一个 app 有多个窗口时会平铺显示（最多4个），而不是只显示最前面那个。")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: 4) {
                    Text("帧率上限：\(settings.frameRate) fps")
                    Slider(value: Binding(
                        get: { Double(settings.frameRate) },
                        set: { settings.frameRate = Int($0) }
                    ), in: 10...60, step: 5)
                    Text("越高越流畅但越耗资源。预览用途 30fps 足够。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("预览宽度：\(Int(settings.previewWidth)) pt")
                    Slider(value: $settings.previewWidth, in: 240...600, step: 20)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 420, height: 360)
    }
}
