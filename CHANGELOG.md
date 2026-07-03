# Changelog

All notable changes to DockPeek will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-07-03

### Added
- 🎬 实时流预览 - 基于 ScreenCaptureKit，30fps 流畅预览
- 🪟 多窗口平铺模式 - 一个 app 多个窗口时可平铺显示（最多 4 个）
- ⚙️ 完整设置界面 - 可调帧率、预览宽度、悬停延迟、圆角半径
- 🚀 开机自启动 - 可在设置中开关，系统登录时自动运行
- 🎯 智能悬停检测 - 通过 Accessibility API 读取 Dock 图标位置
- 💡 性能优化 - 悬停才捕获、离开即停流，CPU/GPU 占用极低
- 📊 菜单栏入口 - SF Symbol 图标，总开关、设置、关于、退出
- 🎨 流畅动画 - 预览窗口淡入淡出，圆角阴影
- 📦 DMG 安装包 - 拖拽式安装体验
- 📝 完整文档 - README、LICENSE、CONTRIBUTING

### Technical Details
- Swift 6.0 + SwiftUI + AppKit
- ScreenCaptureKit for real-time window capture
- Accessibility API for Dock icon detection
- ServiceManagement for launch at login
- UserDefaults for persistent settings

---

## [Unreleased]

### Planned
- 真正的多窗口平铺（每个窗口独立流）
- 黑白名单（排除密码管理器等敏感 app）
- 更精美的 app 图标
- 代码签名和公证

---

[1.0.0]: https://github.com/你的用户名/DockPeek/releases/tag/v1.0.0
