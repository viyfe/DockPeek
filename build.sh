#!/bin/bash
set -e

# DockPeek 构建脚本：编译 → 打包成 .app bundle → 可选代码签名

BUILD_DIR=".build/release"
APP_NAME="DockPeek"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS="$APP_BUNDLE/Contents"
MACOS="$CONTENTS/MacOS"
RESOURCES="$CONTENTS/Resources"

echo "🔨 编译 Release 版本..."
swift build -c release

echo "📦 打包 .app bundle..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS" "$RESOURCES"

# 拷贝可执行文件
cp "$BUILD_DIR/$APP_NAME" "$MACOS/"

# 拷贝 Info.plist
cp Info.plist "$CONTENTS/"

# 如果有 app 图标（.icns），拷进去
if [ -f "AppIcon.icns" ]; then
    cp AppIcon.icns "$RESOURCES/"
fi

echo "✅ .app bundle 已生成: $APP_BUNDLE"

# 可选：代码签名（需要开发者证书）
# 如果你有证书，取消下面这行注释，替换成你的签名身份
# codesign --force --deep --sign "Developer ID Application: Your Name" "$APP_BUNDLE"

echo ""
echo "🚀 可以这样启动:"
echo "   open $APP_BUNDLE"
echo ""
echo "💡 首次运行记得去『系统设置 → 隐私与安全性』授予:"
echo "   - 辅助功能"
echo "   - 屏幕录制"
