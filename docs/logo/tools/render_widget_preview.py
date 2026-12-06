#!/usr/bin/env python3
"""Render the 4x2 widget picker preview.

`widget_info.xml` exposes this PNG as `android:previewImage`; the earlier
`previewLayout` attempt showed an empty cell on Pixel Launcher.  The PNG
mirrors the current widget layout (title + primary button + status).
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "flutter_app" / "android" / "app" / "src" / "main" / "res" / "drawable-nodpi" / "widget_preview.png"

PAPER = "#F5FAFC"
ICON = "#171C1E"
MUTED = "#3F484B"
PRIMARY = "#00677D"
ON_PRIMARY = "#FFFFFF"
ICON_SILHOUETTE = ROOT / "docs" / "logo" / "icon-silhouette.png"


def font(path: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size)


def centered(draw: ImageDraw.ImageDraw, box: tuple[int, int, int, int], text: str, f: ImageFont.FreeTypeFont, fill: str) -> None:
    left, top, right, bottom = draw.textbbox((0, 0), text, font=f)
    x = box[0] + (box[2] - box[0] - (right - left)) / 2 - left
    y = box[1] + (box[3] - box[1] - (bottom - top)) / 2 - top
    draw.text((x, y), text, font=f, fill=fill)


def main() -> None:
    image = Image.new("RGBA", (640, 320), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle((8, 8, 632, 312), radius=48, fill=PAPER)

    # Widget title row: the P15 seigaiha water-drop silhouette in header colour.
    if ICON_SILHOUETTE.exists():
        icon = Image.open(ICON_SILHOUETTE).convert("RGBA")
        icon.thumbnail((40, 40), Image.Resampling.LANCZOS)
        image.alpha_composite(icon, (32 + (44 - icon.width) // 2, 34))
    else:
        # Fallback for checkouts predating the P15 icon.
        draw.polygon([(50, 34), (41, 50), (59, 50)], fill=ICON)
        draw.ellipse((41, 44, 59, 60), fill=ICON)

    title = font(r"C:\Windows\Fonts\msyhbd.ttc", 30)
    body = font(r"C:\Windows\Fonts\msyh.ttc", 24)
    button_font = font(r"C:\Windows\Fonts\msyhbd.ttc", 30)

    draw.text((86, 34), "出水控制", font=title, fill=ICON)
    draw.rounded_rectangle((32, 112, 608, 216), radius=52, fill=PRIMARY)
    centered(draw, (32, 112, 608, 216), "点击设置", button_font, ON_PRIMARY)
    centered(draw, (32, 232, 608, 286), "未配置 · 点击设置", body, MUTED)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    image.save(OUT, optimize=True)
    print(f"wrote {OUT} ({image.width}x{image.height})")


if __name__ == "__main__":
    main()
