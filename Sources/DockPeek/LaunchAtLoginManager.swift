import Foundation
import ServiceManagement

/// 开机自启动管理器。用 macOS 13+ 的 SMAppService API。
/// macOS 12 及以下用老的 SMLoginItemSetEnabled，已废弃但兼容。
@available(macOS 12.3, *)
final class LaunchAtLoginManager {

    static let shared = LaunchAtLoginManager()

    private init() {}

    /// 检查当前是否已启用开机自启动
    var isEnabled: Bool {
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        } else {
            // macOS 12 无法直接查询状态，只能信任 Settings 里存的值
            return Settings.shared.launchAtLogin
        }
    }

    /// 设置开机自启动开关
    func setEnabled(_ enabled: Bool) {
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    if SMAppService.mainApp.status == .enabled {
                        // 已经启用，不重复注册
                        return
                    }
                    try SMAppService.mainApp.register()
                    NSLog("[DockPeek] 开机自启动已启用")
                } else {
                    if SMAppService.mainApp.status == .notRegistered {
                        // 已经是未注册状态，不重复注销
                        return
                    }
                    try SMAppService.mainApp.unregister()
                    NSLog("[DockPeek] 开机自启动已禁用")
                }
            } catch {
                NSLog("[DockPeek] 设置开机自启动失败: \(error)")
                // 失败也把 Settings 回滚，保持 UI 和实际状态一致
                Settings.shared.launchAtLogin = !enabled
            }
        } else {
            // macOS 12 用老 API（已废弃，但能用）
            #if canImport(ServiceManagement)
            let success = SMLoginItemSetEnabled("com.dockpeek.app" as CFString, enabled)
            if success {
                NSLog("[DockPeek] 开机自启动已\(enabled ? "启用" : "禁用") (macOS 12)")
            } else {
                NSLog("[DockPeek] 设置开机自启动失败 (macOS 12)")
                Settings.shared.launchAtLogin = !enabled
            }
            #endif
        }
    }

    /// app 启动时调用，同步 Settings 里的值和实际状态
    func syncOnLaunch() {
        let actualEnabled = isEnabled
        if Settings.shared.launchAtLogin != actualEnabled {
            NSLog("[DockPeek] 同步开机自启动状态: \(actualEnabled)")
            Settings.shared.launchAtLogin = actualEnabled
        }
    }
}
