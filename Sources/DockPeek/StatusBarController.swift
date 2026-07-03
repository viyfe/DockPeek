import AppKit

/// 菜单栏图标 + 下拉菜单。这是用户唯一能看到的入口（app 本体是 accessory，无 dock 图标）。
@available(macOS 12.3, *)
final class StatusBarController {

    private let statusItem: NSStatusItem
    private var settingsWindow: SettingsWindow?
    private var aboutWindow: AboutWindow?

    /// 总开关切换时回调 AppDelegate，启停轮询。
    var onToggleEnabled: ((Bool) -> Void)?

    init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        configureButton()
        buildMenu()
    }

    private func configureButton() {
        guard let button = statusItem.button else { return }
        // 用 SF Symbol 当菜单栏图标，跟随系统明暗自动适配。
        let img = NSImage(systemSymbolName: "rectangle.on.rectangle.angled",
                          accessibilityDescription: "DockPeek")
        img?.isTemplate = true
        button.image = img
    }

    private func buildMenu() {
        let menu = NSMenu()

        // 启用开关
        let toggle = NSMenuItem(title: "启用预览", action: #selector(toggleEnabled), keyEquivalent: "")
        toggle.target = self
        toggle.state = Settings.shared.enabled ? .on : .off
        menu.addItem(toggle)

        menu.addItem(.separator())

        let settings = NSMenuItem(title: "设置…", action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)

        let about = NSMenuItem(title: "关于 DockPeek", action: #selector(openAbout), keyEquivalent: "")
        about.target = self
        menu.addItem(about)

        menu.addItem(.separator())

        let quit = NSMenuItem(title: "退出 DockPeek", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        statusItem.menu = menu
    }

    // MARK: - Actions

    @objc private func toggleEnabled(_ sender: NSMenuItem) {
        let newValue = !Settings.shared.enabled
        Settings.shared.enabled = newValue
        sender.state = newValue ? .on : .off
        onToggleEnabled?(newValue)
    }

    @objc private func openSettings() {
        if settingsWindow == nil {
            settingsWindow = SettingsWindow()
        }
        settingsWindow?.show()
    }

    @objc private func openAbout() {
        if aboutWindow == nil {
            aboutWindow = AboutWindow()
        }
        aboutWindow?.show()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
