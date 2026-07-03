#!/bin/bash
set -e

# 用 sips 生成一张 1024x1024 的纯色底图 + 文字，再用 iconutil 制作 .icns
# 这是个临时占位图标，后续可以换成设计师做的精美版本。

ICONSET="AppIcon.iconset"
SOURCE="icon_source.png"

echo "🎨 生成源图像 (1024x1024)..."

# 用 Python + PIL 画一个简单图标：渐变背景 + D 字母 + 窗口预览隐喻
python3 - <<PYEND
from PIL import Image, ImageDraw, ImageFont
import os

size = 1024
img = Image.new('RGB', (size, size), '#1F2937')
draw = ImageDraw.Draw(img)

# 渐变背景：深灰到稍亮的灰
for y in range(size):
    c = int(31 + (56 - 31) * (y / size))
    draw.rectangle([(0, y), (size, y+1)], fill=(c, c+10, c+20))

# 中心画个圆角矩形代表"预览窗口"
rect_w, rect_h = 720, 480
rect_x = (size - rect_w) // 2
rect_y = (size - rect_h) // 2 - 60
draw.rounded_rectangle(
    [(rect_x, rect_y), (rect_x + rect_w, rect_y + rect_h)],
    radius=40,
    fill='#374151',
    outline='#60A5FA',
    width=8
)

# 窗口里再画几条横线暗示"内容"
for i in range(3):
    ly = rect_y + 100 + i * 80
    draw.rounded_rectangle(
        [(rect_x + 60, ly), (rect_x + rect_w - 60, ly + 40)],
        radius=8,
        fill='#4B5563'
    )

# 底部画个字母 D（DockPeek 首字母）
try:
    # 尝试用系统字体，不一定所有 macOS 都有 Helvetica.ttc，fallback 到默认
    font = ImageFont.truetype('/System/Library/Fonts/Helvetica.ttc', 280)
except:
    font = ImageFont.load_default()

text = "D"
bbox = draw.textbbox((0, 0), text, font=font)
text_w = bbox[2] - bbox[0]
text_h = bbox[3] - bbox[1]
text_x = (size - text_w) // 2
text_y = rect_y + rect_h + 80

draw.text((text_x, text_y), text, fill='#60A5FA', font=font)

img.save('$SOURCE')
print("✅ 源图生成完成: $SOURCE")
PYEND

echo "📐 生成各尺寸图标..."
rm -rf "$ICONSET"
mkdir "$ICONSET"

# macOS .icns 需要的所有尺寸
sips -z 16 16     "$SOURCE" --out "$ICONSET/icon_16x16.png" > /dev/null
sips -z 32 32     "$SOURCE" --out "$ICONSET/icon_16x16@2x.png" > /dev/null
sips -z 32 32     "$SOURCE" --out "$ICONSET/icon_32x32.png" > /dev/null
sips -z 64 64     "$SOURCE" --out "$ICONSET/icon_32x32@2x.png" > /dev/null
sips -z 128 128   "$SOURCE" --out "$ICONSET/icon_128x128.png" > /dev/null
sips -z 256 256   "$SOURCE" --out "$ICONSET/icon_128x128@2x.png" > /dev/null
sips -z 256 256   "$SOURCE" --out "$ICONSET/icon_256x256.png" > /dev/null
sips -z 512 512   "$SOURCE" --out "$ICONSET/icon_256x256@2x.png" > /dev/null
sips -z 512 512   "$SOURCE" --out "$ICONSET/icon_512x512.png" > /dev/null
sips -z 1024 1024 "$SOURCE" --out "$ICONSET/icon_512x512@2x.png" > /dev/null

echo "🔧 合成 .icns..."
iconutil -c icns "$ICONSET" -o AppIcon.icns

echo "🧹 清理临时文件..."
rm -rf "$ICONSET" "$SOURCE"

echo "✅ AppIcon.icns 已生成！"
echo ""
echo "💡 这是个临时占位图标，如果要换精美版本："
echo "   1. 用设计工具做一张 1024x1024 的 PNG"
echo "   2. 替换 icon_source.png"
echo "   3. 重新运行本脚本"
