# 📦 DockPeek 项目总览

## 🎯 项目简介

**DockPeek** 是一个 macOS 原生工具，实现了类似 Windows 任务栏的窗口预览功能。把鼠标悬停到 Dock 图标上，就能看到该 app 的实时窗口内容 —— 不是静态截图，而是真正的 30fps 实时流，视频继续播放、动画继续跑。

**核心差异化**：相比现有开源工具 DockDoor（只抓一帧静态图），DockPeek 基于 ScreenCaptureKit 实现真正的实时流预览。

---

## 📂 项目结构

```
dockpeek/
├── .github/
│   └── ISSUE_TEMPLATE/          # GitHub Issue 模板
│       ├── bug_report.md
│       └── feature_request.md
├── .build/release/
│   └── DockPeek.app             # 构建产物（已打包的 app）
├── Sources/DockPeek/            # 源代码
│   ├── main.swift               # 入口，设置 accessory 模式
│   ├── AppDelegate.swift        # 核心粘合层：轮询→命中测试→起流
│   ├── DockObserver.swift       # AX 树读取，拿 Dock 图标位置
│   ├── WindowCapturer.swift     # ScreenCaptureKit 实时流
│   ├── PreviewPanel.swift       # 单窗口预览面板
│   ├── MultiPreviewPanel.swift  # 多窗口平铺面板
│   ├── StatusBarController.swift # 菜单栏图标+菜单
│   ├── Settings.swift           # UserDefaults 持久化
│   ├── SettingsWindow.swift     # SwiftUI 设置界面
│   ├── AboutWindow.swift        # 关于窗口
│   └── LaunchAtLoginManager.swift # 开机自启动
├── assets/                      # 演示素材（截图、GIF）
│   └── README.md                # 素材制作指南
├── Package.swift                # Swift Package Manager 配置
├── Info.plist                   # Bundle 元数据
├── AppIcon.icns                 # App 图标
├── build.sh                     # 编译+打包脚本
├── make_dmg.sh                  # 生成 DMG 安装包脚本
├── generate_icon.sh             # 图标生成脚本
├── README.md                    # 主文档（GitHub 首页）
├── LICENSE                      # MIT 许可证
├── CHANGELOG.md                 # 版本更新日志
├── CONTRIBUTING.md              # 贡献指南
├── PUBLISH.md                   # 发布到 GitHub 完整指南
└── .gitignore                   # Git 忽略规则
```

---

## ✨ 核心功能

### 1. 实时流预览
- 基于 ScreenCaptureKit，30fps 流畅预览
- 视频播放器在播放就实时显示播放画面
- 网页动画、进度条、加载状态都实时更新

### 2. 多窗口支持
- **单窗口模式**（默认）：只显示最前面的窗口
- **多窗口平铺**：一个 app 多个窗口时水平平铺（最多 4 个）

### 3. 高度可定制
- 悬停触发延迟：0-500ms
- 帧率控制：10-60fps
- 预览宽度：240-600pt
- 圆角半径：0-24px
- 开机自启动：可开可关

### 4. 性能优化
- 悬停才捕获，不是常驻监控
- 离开即停流，CPU/GPU 占用极低
- 智能延迟触发，防止快速扫过时频繁起流

---

## 🛠️ 技术栈

- **Swift 6.0** — 主要开发语言
- **SwiftUI** — 设置界面、关于窗口
- **AppKit** — 菜单栏、预览面板、窗口管理
- **ScreenCaptureKit** — 实时窗口捕获（macOS 12.3+）
- **Accessibility API** — 读取 Dock 图标位置
- **ServiceManagement** — 开机自启动管理

---

## 🔑 核心技术实现

### 1. 悬停检测（最难的部分）

**问题**：Dock 是系统进程，不暴露任何 hover 事件。

**解决方案**：
1. 用 `AXUIElement` 读取 Dock 的 Accessibility 树，拿到每个 `AXDockItem` 的屏幕坐标和标题
2. 用 `NSEvent.addGlobalMonitorForEvents` 全局监听鼠标位置
3. 自己做命中测试，判断光标落在哪个图标矩形里
4. 通过标题匹配 `NSWorkspace.runningApplications` 拿到进程 PID

**坐标系陷阱**：AX 坐标是左上原点，AppKit 是左下原点，必须翻转 Y。

### 2. 实时流捕获

```swift
let filter = SCContentFilter(desktopIndependentWindow: window)
let config = SCStreamConfiguration()
config.minimumFrameInterval = CMTime(value: 1, timescale: 30) // 30fps
let stream = SCStream(filter: filter, configuration: config, delegate: nil)
try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
try await stream.startCapture()
```

每一帧通过 `SCStreamOutput` 回调 → `CIContext` 转 `CGImage` → 喂给预览面板。

### 3. 性能关键

- **悬停延迟**：鼠标停在图标上 > 延迟时长才真正起流
- **离开即停**：`stream.stopCapture()` 立刻调用
- **降低分辨率**：预览只有几百 pt 宽，按比例缩放捕获分辨率
- **可调帧率**：默认 30fps，用户可降到 15fps 省电

---

## 🚀 快速开始

### 构建

```bash
cd /Volumes/BackupMaster/claude_code/dockpeek
./build.sh
```

### 启动

```bash
open .build/release/DockPeek.app
```

### 生成 DMG

```bash
./make_dmg.sh
```

---

## 📊 对比 DockDoor

| 功能 | DockDoor | DockPeek |
|------|----------|----------|
| 预览方式 | 静态截图（一帧） | **实时流 30fps** |
| 视频播放 | 冻结画面 | **持续播放** |
| 多窗口 | ❌ | **✅ 平铺显示** |
| 开机自启动 | ❌ | **✅ 可开关** |
| 参数可调 | 无 | **✅ 帧率/宽度/延迟全可调** |
| 完整 UI | 简单 | **✅ 菜单栏+设置+关于** |

---

## 📝 待办事项 / 路线图

- [x] 实时流预览
- [x] 悬停检测与命中测试
- [x] 可调参数（帧率/宽度/延迟）
- [x] 开机自启动
- [x] 多窗口平铺（基础版）
- [ ] 真正的多窗口平铺（每个窗口独立流）
- [ ] 黑白名单（排除密码管理器等敏感 app）
- [ ] 更精美的 app 图标
- [ ] 代码签名和公证

---

## 🎓 开发文档

- **README.md** — 面向用户的主文档
- **CONTRIBUTING.md** — 贡献指南，代码风格、提交流程
- **PUBLISH.md** — 发布到 GitHub 的完整步骤
- **CHANGELOG.md** — 版本更新日志
- **assets/README.md** — 演示素材制作指南

---

## 📄 开源协议

MIT License - 完全开源，可商用。

---

## 🙏 致谢

- 灵感来自 [DockDoor](https://github.com/ejbills/DockDoor)
- ScreenCaptureKit 官方文档
- macOS 开源社区

---

**当前版本**：1.0.0  
**最后更新**：2026-07-03  
**项目位置**：`/Volumes/BackupMaster/claude_code/dockpeek/`
