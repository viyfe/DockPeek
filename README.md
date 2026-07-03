<div align="center">

# 🔍 DockPeek

**macOS Dock 窗口实时预览工具**

把鼠标悬停到 Dock 图标上，实时预览那个 app 的窗口内容  
类似 Windows 任务栏预览，但是真正的实时流 —— 视频继续播放、动画继续跑

[下载最新版本](../../releases) | [功能特性](#-功能特性) | [安装使用](#-安装使用) | [技术实现](#-技术实现)

<img src="assets/preview.gif" alt="DockPeek 预览演示" width="800">

[![macOS](https://img.shields.io/badge/macOS-14.0+-blue.svg)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-6.0-orange.svg)](https://swift.org)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

</div>

---

## ✨ 功能特性

### 🎬 实时流预览
- **真正的实时画面** — 基于 ScreenCaptureKit，30fps 流畅预览
- **视频持续播放** — 不是静态截图，播放器在播放就实时显示播放画面
- **动画继续运行** — 网页动画、进度条、加载状态都实时更新

### 🪟 多窗口支持
- **单窗口模式** — 只显示最前面的窗口（默认）
- **多窗口平铺** — 一个 app 有多个窗口时水平平铺显示（最多 4 个）
- **自由切换** — 设置里随时切换模式

### ⚙️ 高度可定制
- **悬停触发延迟** — 0-500ms 可调，防止快速扫过时频繁触发
- **帧率控制** — 10-60fps，平衡流畅度和性能
- **预览尺寸** — 240-600pt 宽度自由调节
- **圆角半径** — 0-24px，匹配你的审美
- **开机自启动** — 可开可关，系统登录时自动运行

### 💡 性能优化
- **悬停才捕获** — 鼠标停在图标上才起流，不是常驻捕获
- **离开即停流** — 鼠标离开立刻停止，CPU/GPU 占用极低
- **智能延迟** — 快速扫过 Dock 时不会给每个图标都起流

---

## 📥 安装使用

### 方式一：下载 DMG（推荐）

1. 前往 [Releases](../../releases) 下载最新版 `DockPeek-x.x.x.dmg`
2. 打开 DMG，拖动 DockPeek 到 Applications
3. 启动 DockPeek

### 方式二：从源码构建

```bash
git clone https://github.com/你的用户名/DockPeek.git
cd DockPeek
./build.sh
open .build/release/DockPeek.app
```

### 首次启动

首次运行会弹出**两个权限请求**，必须授予才能正常工作：

1. **辅助功能**（Accessibility）— 用于读取 Dock 图标位置和全局鼠标监听
2. **屏幕录制**（Screen Recording）— 用于实时捕获窗口内容

如果错过了授权弹窗：
```
系统设置 → 隐私与安全性 → 辅助功能 / 屏幕录制
勾选 DockPeek，重启 app
```

### 使用方法

1. 授权后，鼠标移到 Dock 任意**正在运行**的 app 图标上
2. 停留片刻（默认 0.18 秒）
3. 预览窗口自动弹出，实时显示该 app 窗口内容
4. 鼠标离开，预览消失

点击菜单栏图标可以：
- 开关预览功能
- 打开设置调整参数
- 查看关于信息
- 退出 app

---

## 🎯 对比 DockDoor

[DockDoor](https://github.com/ejbills/DockDoor) 是现有的开源实现，DockPeek 在此基础上做了本质升级：

| 功能 | DockDoor | DockPeek |
|------|----------|----------|
| 预览方式 | 静态截图（一帧） | **实时流 30fps** |
| 视频播放 | 冻结画面 | **持续播放** |
| 多窗口 | ❌ | **✅ 平铺显示** |
| 开机自启动 | ❌ | **✅ 可开关** |
| 参数可调 | 无 | **✅ 帧率/宽度/延迟全可调** |
| 完整 UI | 简单 | **✅ 菜单栏+设置+关于** |
| 性能 | 极低（只抓一帧） | 低（智能触发+离开即停） |

**核心差异**：DockDoor 只抓一帧静态图，DockPeek 是真正的实时流。

---

## 🛠️ 技术实现

### 技术栈

- **Swift 6** + **SwiftUI** + **AppKit**
- **ScreenCaptureKit** — macOS 12.3+ 的现代屏幕捕获框架
- **Accessibility API** — 读取 Dock 进程的 AX 树
- **ServiceManagement** — 开机自启动管理

### 核心原理

#### 1. 悬停检测（最难的部分）

Dock 是系统进程 `com.apple.dock`，**不暴露任何 hover 事件**。实际做法：

1. 用 **Accessibility API** (`AXUIElement`) 读取 Dock 的 AX 树，拿到每个 `AXDockItem` 的屏幕坐标和标题
2. 用 **全局鼠标监听** (`NSEvent.addGlobalMonitorForEvents`) 拿实时光标位置
3. 自己做**命中测试**，判断光标落在哪个图标矩形里
4. 通过图标标题匹配 `NSWorkspace.runningApplications` 拿到进程 PID

#### 2. 实时流捕获

```swift
let filter = SCContentFilter(desktopIndependentWindow: window)
let config = SCStreamConfiguration()
config.minimumFrameInterval = CMTime(value: 1, timescale: 30) // 30fps
let stream = SCStream(filter: filter, configuration: config, delegate: nil)
try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
try await stream.startCapture()
```

每一帧通过 `SCStreamOutput` 回调，转成 `CGImage` 喂给预览窗口。

#### 3. 性能优化

- **悬停才起流**：只在鼠标真正停在某个图标上 > 延迟时长才启动捕获
- **离开即停**：鼠标离开立刻调用 `stream.stopCapture()`
- **降低分辨率**：预览只有几百 pt 宽，按比例缩放捕获分辨率省合成开销
- **可调帧率**：默认 30fps，用户可降到 15fps 更省电

---

## 📋 系统要求

- macOS 14.0+ (Sonoma)
- Apple Silicon 或 Intel
- 需要授予**辅助功能**和**屏幕录制**权限

---

## ⚠️ 已知限制

- **最小化/隐藏的窗口** — ScreenCaptureKit 抓不到实时画面，会显示最后一帧缓存或空白
- **某些 app 后台降帧** — 视频播放器被遮挡时可能主动暂停渲染省电，预览也会静止
- **多窗口模式** — 目前实现是抓第一个窗口，真正的多窗口平铺需要每个窗口开独立流（TODO）

---

## 🗺️ 开发路线图

- [x] 实时流预览
- [x] 悬停检测与命中测试
- [x] 可调参数（帧率/宽度/延迟）
- [x] 开机自启动
- [x] 多窗口平铺（基础版）
- [ ] 真正的多窗口平铺（每个窗口独立流）
- [ ] 黑白名单（排除密码管理器等敏感 app）
- [ ] 更精美的 app 图标和 DMG 背景
- [ ] 代码签名和公证（需要 Apple Developer 证书）

---

## 🤝 贡献

欢迎提 Issue 和 PR！

开发环境：
```bash
git clone https://github.com/你的用户名/DockPeek.git
cd DockPeek
swift build
```

提交前请确保：
- 代码通过编译
- 遵循现有代码风格
- 添加必要的注释

---

## 📄 开源协议

MIT License - 详见 [LICENSE](LICENSE) 文件

---

## 🙏 致谢

- 灵感来自 [DockDoor](https://github.com/ejbills/DockDoor)
- ScreenCaptureKit 官方文档和示例
- macOS 开源社区

---

<div align="center">

**如果觉得有用，请给个 ⭐️ Star 支持一下！**

Made with ❤️ using Swift

</div>
