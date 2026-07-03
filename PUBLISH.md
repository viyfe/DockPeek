# 🚀 发布到 GitHub 完整指南

## 📋 发布前检查清单

- [ ] 代码编译通过 (`swift build -c release`)
- [ ] 在真机上测试过所有功能
- [ ] 授权了辅助功能和屏幕录制权限
- [ ] 更新了 `Info.plist` 里的版本号
- [ ] 更新了 `CHANGELOG.md`
- [ ] 准备了演示 GIF 和截图（放在 `assets/` 目录）
- [ ] 生成了 DMG 安装包

---

## 1️⃣ 初始化 Git 仓库

```bash
cd /Volumes/BackupMaster/claude_code/dockpeek

# 初始化 git（如果还没有）
git init

# 添加所有文件
git add .

# 首次提交
git commit -m "Initial commit: DockPeek v1.0.0

- Real-time window preview for macOS Dock
- Multi-window tiling mode
- Customizable settings (FPS, width, delay, corner radius)
- Launch at login support
- Complete menu bar UI

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

## 2️⃣ 创建 GitHub 仓库

### 方式一：用 GitHub CLI（推荐）

```bash
# 安装 gh（如果没有）
brew install gh

# 登录 GitHub
gh auth login

# 创建公开仓库
gh repo create DockPeek --public --source=. --remote=origin

# 推送代码
git push -u origin main
```

### 方式二：手动创建

1. 访问 https://github.com/new
2. 仓库名：`DockPeek`
3. 描述：`macOS Dock 窗口实时预览工具 - 类似 Windows 任务栏预览，但是真正的实时流`
4. 选择 Public
5. **不要**勾选 "Add a README file"（我们已经有了）
6. 点击 "Create repository"
7. 按照页面提示关联远程仓库：

```bash
git remote add origin https://github.com/你的用户名/DockPeek.git
git branch -M main
git push -u origin main
```

---

## 3️⃣ 生成 DMG 安装包

```bash
# 确保 app 已构建
./build.sh

# 生成 DMG
./make_dmg.sh

# 会生成 DockPeek-1.0.0.dmg
```

---

## 4️⃣ 创建 GitHub Release

### 方式一：用 GitHub CLI（推荐）

```bash
# 打标签并创建 Release
gh release create v1.0.0 \
  DockPeek-1.0.0.dmg \
  --title "DockPeek 1.0.0" \
  --notes "## 🎉 首次发布

### ✨ 功能特性

- 🎬 **实时流预览** — 基于 ScreenCaptureKit，30fps 流畅预览
- 🪟 **多窗口平铺** — 一个 app 多个窗口时平铺显示
- ⚙️ **高度可定制** — 帧率、宽度、延迟、圆角全可调
- 🚀 **开机自启动** — 可在设置中开关
- 💡 **性能优化** — 悬停才捕获，离开即停流

### 📥 安装

1. 下载 \`DockPeek-1.0.0.dmg\`
2. 打开 DMG，拖动 DockPeek 到 Applications
3. 启动 DockPeek，授予辅助功能和屏幕录制权限

### 📋 系统要求

- macOS 14.0+ (Sonoma)
- Apple Silicon 或 Intel

### 🙏 致谢

灵感来自 [DockDoor](https://github.com/ejbills/DockDoor)

完整更新日志见 [CHANGELOG.md](CHANGELOG.md)"
```

### 方式二：网页手动创建

1. 访问 `https://github.com/你的用户名/DockPeek/releases/new`
2. Tag version: `v1.0.0`
3. Release title: `DockPeek 1.0.0`
4. 描述：复制上面的 Release notes
5. 上传 `DockPeek-1.0.0.dmg`
6. 点击 "Publish release"

---

## 5️⃣ 完善 README（可选但推荐）

### 添加演示 GIF

1. 录制演示视频：
   - 打开一个视频播放器播放视频
   - 鼠标移到 Dock 图标上
   - 预览窗口弹出，视频继续播放
   - 鼠标离开，预览消失

2. 转成 GIF（用 [Gifski](https://gif.ski/)）

3. 放到 `assets/preview.gif`

4. 提交：
```bash
git add assets/preview.gif
git commit -m "Add demo GIF"
git push
```

### 更新 Badge 链接

编辑 `README.md`，把所有 `你的用户名` 替换成实际 GitHub 用户名。

---

## 6️⃣ 设置仓库选项（可选）

访问 `https://github.com/你的用户名/DockPeek/settings`：

### General
- **Description**: `macOS Dock 窗口实时预览工具 - 类似 Windows 任务栏预览，但是真正的实时流`
- **Website**: 留空或填项目主页
- **Topics**: `macos`, `swift`, `dock`, `window-preview`, `screencapturekit`, `swiftui`

### Features
- ✅ Issues
- ✅ Discussions（可选，用于讨论）
- ❌ Projects
- ❌ Wiki

### Pull Requests
- ✅ Allow merge commits
- ✅ Allow squash merging
- ✅ Allow rebase merging

---

## 7️⃣ 宣传（可选）

### Reddit
- r/MacApps
- r/macOS
- r/swift

### Hacker News
- https://news.ycombinator.com/submit

### Twitter/X
发个推介绍项目，@相关技术社区

### ProductHunt
创建产品页，收集反馈

---

## 🔄 后续更新流程

```bash
# 1. 改代码
# 2. 更新版本号（Info.plist + make_dmg.sh）
# 3. 更新 CHANGELOG.md
# 4. 提交
git add .
git commit -m "Release v1.1.0: 新功能描述"
git push

# 5. 重新构建
./build.sh
./make_dmg.sh

# 6. 创建新 Release
gh release create v1.1.0 DockPeek-1.1.0.dmg \
  --title "DockPeek 1.1.0" \
  --notes "见 CHANGELOG.md"
```

---

## 📝 注意事项

### 代码签名（可选但推荐）

如果有 Apple Developer 证书，建议签名：

1. 在 `build.sh` 里取消注释签名那行
2. 替换成你的签名身份：
```bash
codesign --force --deep --sign "Developer ID Application: Your Name" "$APP_BUNDLE"
```

### 公证（Notarization）

签名后还可以公证，避免用户下载时被 Gatekeeper 拦截：

```bash
# 需要 Apple Developer 账号
xcrun notarytool submit DockPeek-1.0.0.dmg \
  --apple-id "你的邮箱" \
  --team-id "你的Team ID" \
  --password "app专用密码"
```

但对于开源项目，不签名不公证也 OK，用户自己右键打开绕过即可。

---

🎉 **完成！你的项目已经开源了！**
