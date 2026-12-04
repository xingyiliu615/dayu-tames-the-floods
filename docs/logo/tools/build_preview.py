#!/usr/bin/env python3
"""Render the final bowl-and-drop mark under the three Android icon masks.

Output: docs/logo/preview.png

The sheet shows the same geometry that `export_logo.py` writes into the Android
vectors, at the launcher mark size declared by bowl-drop.svg.  It is a visual
check only; the numeric limits are enforced by tool/check_icon_padding.py.
"""

from __future__ import annotations

import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageChops

sys.path.insert(0, str(Path(__file__).resolve().parent))
import export_logo as logo  # noqa: E402

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "docs" / "logo" / "preview.png"

LIGHT_BG = "#E8F6F8"
DARK_BG = "#00343C"
MONO_BG = "#101719"
INK = "#17343A"
MUTED = "#5D777D"
LINE = "#D7E7EA"
BOARD = "#F3F8F9"

MASKS = (
    ("circle", "圆形", '<circle cx="54" cy="54" r="54"/>'),
    ("rounded", "圆角方形", '<rect x="0" y="0" width="108" height="108" rx="25"/>'),
    (
        "drop",
        "水滴形",
        '<path d="M54 2C54 2 12 49 12 69C12 90 30 106 54 106'
        'C78 106 96 90 96 69C96 49 54 2 54 2Z"/>',
    ),
)

THEMES = (
    (
        "light",
        "浅色",
        LIGHT_BG,
        {
            "body": logo.BOWL,
            "rim": logo.BOWL,
            "inner": logo.BOWL_INNER,
            "foot": logo.BOWL,
            "drop": logo.DROP,
            "highlight": logo.DROP_LIGHT,
        },
        {"highlight": 0.55},
    ),
    (
        "dark",
        "深色",
        DARK_BG,
        {
            "body": logo.PAPER,
            "rim": logo.PAPER,
            "inner": logo.BOWL_INNER,
            "foot": logo.PAPER,
            "drop": logo.DROP_LIGHT,
            "highlight": "#FFFFFF",
        },
        {"highlight": 0.55},
    ),
    (
        "mono",
        "单色",
        MONO_BG,
        {
            "body": "#FFFFFF",
            "rim": "#FFFFFF",
            "foot": "#FFFFFF",
            "drop": "#FFFFFF",
        },
        {},
    ),
)

_counter = 0


def next_id() -> str:
    global _counter
    _counter += 1
    return f"mask-{_counter}"


def tile(markup: str, clip_shape: str, background: str) -> str:
    cid = next_id()
    return f"""
    <svg class="tile" viewBox="0 0 108 108" aria-hidden="true">
      <defs><clipPath id="{cid}">{clip_shape}</clipPath></defs>
      <g clip-path="url(#{cid})">
        <rect width="108" height="108" fill="{background}"/>
        {markup}
      </g>
    </svg>"""


def build_html(shapes: list[dict]) -> str:
    mark_size = logo.icon_mark_size()
    scale = mark_size / logo.MARK_W
    ox = 54.0 - logo.MARK_CX * scale
    oy = 54.0 - logo.MARK_CY * scale
    transformed = logo.transformed(shapes, scale, ox, oy)

    rows = []
    for _key, label, background, fills, alpha in THEMES:
        markup = logo.svg_paths(transformed, fills, alpha)
        cells = "".join(
            f'<div class="cell">{tile(markup, shape, background)}'
            f'<span class="caption">{mask_label}</span></div>'
            for _mask, mask_label, shape in MASKS
        )
        rows.append(
            f"""
        <div class="row">
          <div class="theme">{label}</div>
          {cells}
        </div>"""
        )

    mark_h = mark_size * logo.MARK_H / logo.MARK_W
    splash_ratio = mark_size * (240.0 / 108.0) / 160.0
    return f"""<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<title>F6 apply icon padding preview</title>
<style>
  * {{ box-sizing: border-box; }}
  html, body {{ margin: 0; padding: 0; background: #FFFFFF; }}
  body {{
    color: {INK};
    font-family: "Segoe UI", "Microsoft YaHei", "PingFang SC", sans-serif;
    -webkit-font-smoothing: antialiased;
  }}
  .board {{ width: 1220px; padding: 38px 44px 30px; background: {BOARD}; }}
  h1 {{ margin: 0; font-size: 27px; line-height: 1.15; font-weight: 650; }}
  .sub {{ margin: 9px 0 0; color: {MUTED}; font-size: 13px; line-height: 1.55; }}
  .meta {{
    margin-top: 18px; padding: 11px 15px; border: 1px solid {LINE};
    border-radius: 12px; color: {MUTED}; font-size: 12px;
  }}
  .grid {{ margin-top: 22px; border-top: 1px solid {LINE}; }}
  .head, .row {{
    display: grid; grid-template-columns: 112px repeat(3, 316px);
    gap: 10px; align-items: center;
  }}
  .head {{ padding: 12px 0 6px; color: {MUTED}; font-size: 12px; font-weight: 600; }}
  .row {{ padding: 12px 0 14px; border-top: 1px solid {LINE}; }}
  .row:first-of-type {{ border-top: 0; }}
  .theme {{ font-size: 14px; font-weight: 600; }}
  .cell {{ display: flex; flex-direction: column; align-items: center; gap: 7px; }}
  .tile {{
    display: block; width: 196px; height: 196px;
    filter: drop-shadow(0 6px 14px rgba(23, 52, 58, 0.10));
  }}
  .caption {{ color: {MUTED}; font-size: 11px; }}
  footer {{
    border-top: 1px solid {LINE}; margin-top: 4px; padding-top: 12px;
    color: {MUTED}; font-size: 11px;
  }}
</style>
</head>
<body>
<div class="board">
  <h1>大禹治水 · 应用图标留白预览</h1>
  <p class="sub">同一碗+水珠几何，108dp 自适应图标画布；圆形 / 圆角方形 / 水滴形遮罩，浅色、深色与单色。</p>
  <div class="meta">
    图形外接矩形 {mark_size:.2f} × {mark_h:.2f} dp，居中于 54,54；启动页图形占所在圆直径
    {splash_ratio * 100:.2f}%（≤70%）。背景固定 #00677D，前景为纸色碗 + 浅青水珠。
  </div>
  <div class="grid">
    <div class="head"><span>主题</span><span>圆形</span><span>圆角方形</span><span>水滴形</span></div>
    {''.join(rows)}
  </div>
  <footer>源：docs/logo/explorations/bowl-drop.svg · 由 docs/logo/tools/build_preview.py 生成 · 数值由 check_icon_padding.py 校验</footer>
</div>
</body>
</html>
"""


def main() -> None:
    shapes = logo.parse_shapes()
    html = build_html(shapes)

    edge = logo.find_edge()
    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        page = tmp_path / "preview.html"
        raw = tmp_path / "preview-raw.png"
        page.write_text(html, encoding="utf-8")
        command = [
            edge,
            "--headless=new",
            "--disable-gpu",
            "--hide-scrollbars",
            "--no-first-run",
            "--disable-extensions",
            "--force-device-scale-factor=1",
            "--window-size=1220,1200",
            "--virtual-time-budget=1500",
            f"--user-data-dir={tmp_path / 'profile'}",
            f"--screenshot={raw}",
            page.as_uri(),
        ]
        result = subprocess.run(command, text=True, capture_output=True)
        if not raw.exists():
            raise SystemExit("screenshot failed\n" + result.stdout[-2000:] + result.stderr[-2000:])
        image = Image.open(raw).convert("RGB")
        white = Image.new("RGB", image.size, (255, 255, 255))
        bbox = ImageChops.difference(image, white).getbbox()
        if not bbox:
            raise SystemExit("empty screenshot")
        board = image.crop((0, 0, image.width, bbox[3]))
        board.save(OUT, optimize=True)
        print(f"wrote {OUT} ({board.width}x{board.height})")


if __name__ == "__main__":
    main()
