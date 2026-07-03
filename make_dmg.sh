#!/bin/bash
set -e

# 创建 DMG 安装包，方便用户下载后直接拖到 Applications 安装

APP_NAME="DockPeek"
VERSION="1.0.0"
SOURCE_APP=".build/release/$APP_NAME.app"
DMG_NAME="$APP_NAME-$VERSION.dmg"
VOLUME_NAME="$APP_NAME $VERSION"
TMP_DMG="tmp_$DMG_NAME"

echo "📦 创建 DMG 安装包..."

# 检查 app 是否存在
if [ ! -d "$SOURCE_APP" ]; then
    echo "❌ $SOURCE_APP 不存在，先运行 ./build.sh"
    exit 1
fi

# 创建临时挂载点
TMP_DIR=$(mktemp -d)
mkdir -p "$TMP_DIR"

# 拷贝 app 到临时目录
cp -R "$SOURCE_APP" "$TMP_DIR/"

# 创建 Applications 软链接，方便用户拖动安装
ln -s /Applications "$TMP_DIR/Applications"

# 添加背景图片和窗口样式（可选，这里用最简单的方式）
# 如果要精美 DMG，可以用 create-dmg 工具

# 计算需要的大小
APP_SIZE=$(du -sm "$TMP_DIR" | awk '{print $1}')
DMG_SIZE=$((APP_SIZE + 50))  # 多留 50MB 余量

echo "🔧 生成临时 DMG..."
hdiutil create -srcfolder "$TMP_DIR" \
    -volname "$VOLUME_NAME" \
    -fs HFS+ \
    -fsargs "-c c=64,a=16,e=16" \
    -format UDRW \
    -size ${DMG_SIZE}m \
    "$TMP_DMG"

# 挂载临时 DMG
MOUNT_DIR=$(hdiutil attach -readwrite -noverify -noautoopen "$TMP_DMG" | \
    grep -E '^/dev/' | sed 1q | awk '{print $3}')

echo "🎨 配置 DMG 窗口样式..."

# 设置 Finder 窗口样式
echo '
   tell application "Finder"
     tell disk "'$VOLUME_NAME'"
           open
           set current view of container window to icon view
           set toolbar visible of container window to false
           set statusbar visible of container window to false
           set the bounds of container window to {400, 100, 920, 440}
           set viewOptions to the icon view options of container window
           set arrangement of viewOptions to not arranged
           set icon size of viewOptions to 72
           set position of item "'$APP_NAME'.app" of container window to {140, 120}
           set position of item "Applications" of container window to {380, 120}
           close
           open
           update without registering applications
           delay 2
     end tell
   end tell
' | osascript || true

# 卸载
sync
hdiutil detach "$MOUNT_DIR"

echo "🗜️  压缩 DMG..."
rm -f "$DMG_NAME"
hdiutil convert "$TMP_DMG" -format UDZO -imagekey zlib-level=9 -o "$DMG_NAME"

# 清理
rm -f "$TMP_DMG"
rm -rf "$TMP_DIR"

echo "✅ DMG 已生成: $DMG_NAME"
echo ""
echo "📤 上传到 GitHub Release:"
echo "   1. git tag v$VERSION && git push origin v$VERSION"
echo "   2. gh release create v$VERSION $DMG_NAME --title 'DockPeek $VERSION' --notes '首次发布'"
