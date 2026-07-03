import AppKit

// DockPeek 原型入口。
// 以 accessory 模式运行：不显示 dock 图标、不抢菜单栏，纯后台浮层。
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let delegate = AppDelegate()
app.delegate = delegate
app.run()
