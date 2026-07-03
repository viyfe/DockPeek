import Foundation
import Combine

/// 全局设置中心。所有可调参数集中到这里，UserDefaults 持久化。
/// 同时是 ObservableObject：SwiftUI 设置界面直接双向绑定，改动即存即生效。
/// 任何字段变更都会触发 objectWillChange，并发 .changedNotification 给非 SwiftUI 的监听者
///（AppDelegate / WindowCapturer / PreviewPanel）实时重读。
@available(macOS 12.3, *)
final class Settings: ObservableObject {

    static let shared = Settings()

    /// 设置变更通知。监听者收到后自行重读需要的字段。
    static let changedNotification = Notification.Name("DockPeek.settingsChanged")

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let enabled = "enabled"
        static let frameRate = "frameRate"
        static let previewWidth = "previewWidth"
        static let hoverDelay = "hoverDelay"
        static let cornerRadius = "cornerRadius"
        static let launchAtLogin = "launchAtLogin"
        static let multiWindowMode = "multiWindowMode"
    }

    private init() {
        // 默认值。只在键不存在时写入，不覆盖用户已有设置。
        defaults.register(defaults: [
            Keys.enabled: true,
            Keys.frameRate: 30,
            Keys.previewWidth: 360,
            Keys.hoverDelay: 0.18,
            Keys.cornerRadius: 10,
            Keys.launchAtLogin: false,
            Keys.multiWindowMode: false,
        ])
    }

    // MARK: - 字段
    //
    // 每个字段读 UserDefaults、写时先发 objectWillChange（驱动 SwiftUI 刷新）、
    // 再落盘、再广播通知。不用 @Published 是因为底层真相是 UserDefaults，
    // 手动桥接避免双份状态不同步。

    /// 总开关。关闭时停止轮询、隐藏预览。
    var enabled: Bool {
        get { defaults.bool(forKey: Keys.enabled) }
        set { set(Keys.enabled, newValue) }
    }

    /// 实时流帧率上限。10–60。越低越省。
    var frameRate: Int {
        get { clampInt(defaults.integer(forKey: Keys.frameRate), 10, 60, fallback: 30) }
        set { set(Keys.frameRate, clampInt(newValue, 10, 60, fallback: 30)) }
    }

    /// 预览窗口宽度（pt）。240–640。
    var previewWidth: Double {
        get { clampDouble(defaults.double(forKey: Keys.previewWidth), 240, 640, fallback: 360) }
        set { set(Keys.previewWidth, clampDouble(newValue, 240, 640, fallback: 360)) }
    }

    /// 悬停多久才触发预览（秒）。0–1。防止扫过 dock 时狂起流。
    var hoverDelay: Double {
        get { clampDouble(defaults.double(forKey: Keys.hoverDelay), 0, 1.0, fallback: 0.18) }
        set { set(Keys.hoverDelay, clampDouble(newValue, 0, 1.0, fallback: 0.18)) }
    }

    /// 预览窗口圆角。0–24。
    var cornerRadius: Int {
        get { clampInt(defaults.integer(forKey: Keys.cornerRadius), 0, 24, fallback: 10) }
        set { set(Keys.cornerRadius, clampInt(newValue, 0, 24, fallback: 10)) }
    }

    /// 开机自启动。
    var launchAtLogin: Bool {
        get { defaults.bool(forKey: Keys.launchAtLogin) }
        set { set(Keys.launchAtLogin, newValue) }
    }

    /// 多窗口模式:一个 app 有多个窗口时是否平铺显示。
    var multiWindowMode: Bool {
        get { defaults.object(forKey: Keys.multiWindowMode) as? Bool ?? false }
        set { set(Keys.multiWindowMode, newValue) }
    }

    // MARK: - 内部

    private func set<T>(_ key: String, _ value: T) {
        objectWillChange.send()          // 驱动 SwiftUI 界面刷新
        defaults.set(value, forKey: key)
        NotificationCenter.default.post(name: Settings.changedNotification, object: nil)
    }

    private func clampInt(_ v: Int, _ lo: Int, _ hi: Int, fallback: Int) -> Int {
        guard v != 0 else { return fallback }   // 0 视为未设置
        return min(max(v, lo), hi)
    }

    private func clampDouble(_ v: Double, _ lo: Double, _ hi: Double, fallback: Double) -> Double {
        guard v > 0 else { return fallback }    // 0 / 未设置 → 默认值
        return min(max(v, lo), hi)
    }
}
