#!/bin/bash
set -e

# 创建简单的 DMG 安装包

APP_NAME="DockPeek"
VERSION="1.0.0"
SOURCE_APP=".build/release/$APP_NAME.app"
DMG_NAME="$APP_NAME-$VERSION.dmg"
VOLUME_NAME="$APP_NAME $VERSION"

echo "📦 创建 DMG 安装包..."

# 检查 app 是否存在
if [ ! -d "$SOURCE_APP" ]; then
    echo "❌ $SOURCE_APP 不存在，先运行 ./build.sh"
    exit 1
fi

# 创建临时目录
TMP_DIR=$(mktemp -d)
echo "📂 临时目录: $TMP_DIR"

# 拷贝 app
cp -R "$SOURCE_APP" "$TMP_DIR/"

# 创建 Applications 软链接
ln -s /Applications "$TMP_DIR/Applications"

echo "🔧 生成 DMG..."

# 删除旧的 DMG
rm -f "$DMG_NAME"

# 直接生成压缩的 DMG（跳过复杂的窗口配置）
hdiutil create -volname "$VOLUME_NAME" \
    -srcfolder "$TMP_DIR" \
    -ov -format UDZO \
    -fs HFS+ \
    "$DMG_NAME"

# 清理
rm -rf "$TMP_DIR"

echo "✅ DMG 已生成: $DMG_NAME"
echo ""
echo "📤 下一步: 上传到 GitHub Release"
echo "   gh release create v$VERSION $DMG_NAME --title 'DockPeek $VERSION'"
