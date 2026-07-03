#!/bin/bash
# 把编译出的二进制打包成 .app bundle。
# 必须是 bundle，TCC（屏幕录制 / 辅助功能）权限才能稳定绑定身份，
# 否则每次 swift build 路径变化都会让授权失效。
set -e

cd "$(dirname "$0")"

APP="DockPeek.app"
BIN=".build/debug/DockPeek"

swift build

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
mkdir -p "$APP/Contents/Resources"

cp "$BIN" "$APP/Contents/MacOS/DockPeek"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>DockPeek</string>
    <key>CFBundleIdentifier</key>
    <string>com.dockpeek.prototype</string>
    <key>CFBundleName</key>
    <string>DockPeek</string>
    <key>CFBundleVersion</key>
    <string>0.1</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSScreenCaptureUsageDescription</key>
    <string>DockPeek 需要屏幕录制权限来实时预览窗口内容。</string>
</dict>
</plist>
PLIST

# ad-hoc 签名，让 TCC 有稳定身份可追踪
codesign --force --deep --sign - "$APP"

echo "Built $APP"
