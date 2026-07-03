# 贡献指南

感谢你考虑为 DockPeek 做贡献！

## 🐛 报告 Bug

在提交 Bug 前，请先搜索 [Issues](../../issues) 确认没有重复。

创建 Issue 时请包含：
- macOS 版本
- DockPeek 版本
- 复现步骤
- 预期行为 vs 实际行为
- 截图或视频（如果适用）
- 相关日志（Console.app 搜索 "DockPeek"）

## 💡 功能建议

欢迎提功能建议！请在 Issue 里说明：
- 想要什么功能
- 为什么需要它
- 如何使用它（用例）

## 🔧 提交代码

### 开发环境

```bash
git clone https://github.com/你的用户名/DockPeek.git
cd DockPeek
swift build
```

### 代码风格

- 遵循 Swift API 设计指南
- 用 4 空格缩进
- 类型和协议用 PascalCase，变量和函数用 camelCase
- 注释说明"为什么"而不是"做什么"（代码本身应该自解释）
- 复杂逻辑前加注释解释思路

### 提交流程

1. Fork 本仓库
2. 创建你的功能分支 (`git checkout -b feature/amazing-feature`)
3. 提交改动 (`git commit -m 'Add some amazing feature'`)
4. 推送到分支 (`git push origin feature/amazing-feature`)
5. 开启 Pull Request

### PR 检查清单

- [ ] 代码通过编译 (`swift build`)
- [ ] 在真机上测试过（不是只在模拟器）
- [ ] 授权了辅助功能和屏幕录制权限
- [ ] 没有引入新的警告
- [ ] 添加了必要的注释
- [ ] 更新了 README（如果改了功能）

### 提交信息

用现在时、祈使句：
- ✅ "Add multi-window tiling mode"
- ✅ "Fix memory leak in WindowCapturer"
- ❌ "Added feature"
- ❌ "Fixed bug"

## 🏗️ 项目结构

```
Sources/DockPeek/
├── main.swift              # 入口
├── AppDelegate.swift       # 核心逻辑
├── DockObserver.swift      # AX 树读取
├── WindowCapturer.swift    # ScreenCaptureKit
├── PreviewPanel.swift      # 单窗口预览
├── MultiPreviewPanel.swift # 多窗口预览
├── StatusBarController.swift # 菜单栏
├── Settings.swift          # 持久化设置
├── SettingsWindow.swift    # 设置界面
└── AboutWindow.swift       # 关于窗口
```

## 📝 开发笔记

### 关键技术点

1. **AX 树读取** — Dock 不暴露 hover 事件，只能自己读 AX 树做命中测试
2. **坐标系转换** — AX 坐标是左上原点，AppKit 是左下原点，记得翻转 Y
3. **权限触发时机** — 辅助功能会在 `AXIsProcessTrustedWithOptions` 时弹，屏幕录制会在第一次 `SCShareableContent` 时弹
4. **性能关键** — 必须做到"悬停才起流、离开即停"，否则会常驻占用 GPU

### 常见坑

- `SCStream` 对多窗口支持有限，`SCContentFilter` 没有直接的多窗口 API
- 最小化的窗口 `SCStream` 抓不到实时帧
- SwiftUI 和 AppKit 混用时，窗口需要用 `NSHostingController` 桥接
- `accessory` 模式的 app 弹窗时需要 `NSApp.activate(ignoringOtherApps: true)`

## 🧪 测试建议

手动测试场景：
1. 悬停在单窗口 app（Safari 单标签页）
2. 悬停在多窗口 app（Chrome 多个窗口）
3. 悬停在视频播放器（确认实时播放）
4. 快速扫过 Dock（确认不会频繁起流）
5. 改设置后立即生效（不需要重启）
6. 开机自启动开关生效

## 💬 讨论

有问题或想法？欢迎在 [Discussions](../../discussions) 里聊！

---

再次感谢你的贡献！🎉
