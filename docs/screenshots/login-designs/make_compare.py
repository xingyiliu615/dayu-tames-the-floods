from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

FONT = r"C:\Windows\Fonts\NotoSansSC-VF.ttf"
BASE = Path(__file__).resolve().parent
items = [
    ("flow-step1.png", "A · 分步卡片", "已选定：与首页卡片层级最一致"),
    ("stack-step1.png", "B · 三级卡片", "三级同屏，可回看已完成步骤"),
    ("timeline-step1.png", "C · 步骤时间线", "强调顺序与进度关系"),
    ("focus-step1.png", "D · 沉浸聚焦", "大号步骤编号，单手操作"),
]
width, height = 360, 810
gap = 18
margin = 28
header = 112
footer = 40
sheet = Image.new(
    "RGB",
    (margin * 2 + width * 4 + gap * 3, header + height + footer),
    "#F7F9FB",
)
draw = ImageDraw.Draw(sheet)
title_font = ImageFont.truetype(FONT, 28)
name_font = ImageFont.truetype(FONT, 21)
caption_font = ImageFont.truetype(FONT, 16)
draw.text((margin, 20), "登录页 4 个 MD3 方案 · 第 1 步：手机号", font=title_font, fill="#1B1C1E")
for i, (file, name, caption) in enumerate(items):
    x = margin + i * (width + gap)
    image = Image.open(BASE / file).convert("RGB")
    image.thumbnail((width, height))
    y = header
    sheet.paste(image, (x + (width - image.width) // 2, y))
    draw.text((x, header - 36), name, font=name_font, fill="#3F484B")
    draw.text((x, header + height + 10), caption, font=caption_font, fill="#5C6467")
sheet.save(BASE / "compare.png", quality=92)
print(sheet.size)
