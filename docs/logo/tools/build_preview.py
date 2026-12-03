#!/usr/bin/env python3
"""Build the F6 step-1 logo contact sheet.

The three candidates are plain SVGs in docs/logo/candidates.  This script composes
them into one HTML page (no external assets), screenshots it with headless Edge,
and crops the PNG to the board.  It is intentionally dependency-light: Python
stdlib + Pillow, and Edge only for rasterisation.
"""

from __future__ import annotations

import argparse
import re
import subprocess
import tempfile
from pathlib import Path

from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[3]
CANDIDATES = ROOT / "docs" / "logo" / "candidates"
OUT = ROOT / "docs" / "logo" / "preview.png"

SEED = "#0097A7"
LIGHT_BG = "#E8F6F8"
DARK_BG = "#00343C"
LIGHT_MARK = SEED
DARK_MARK = "#E9FBFE"
INK = "#17343A"
MUTED = "#5D777D"
LINE = "#D7E7EA"
BOARD = "#F3F8F9"

CANDIDATE_META = [
    ("a", "A", "启流", "水滴 + 播放负形", "启动", "a-drop-play.svg"),
    ("b", "B", "通断", "水滴 + 电源负形", "开关", "b-drop-power.svg"),
    ("c", "C", "拨启", "水滴滑钮 + 开关轨道", "启停", "c-drop-toggle.svg"),
]

MASK_NAMES = {"circle": "圆形", "rounded": "圆角方形", "drop": "水滴形"}

_counter = 0


def next_id(prefix: str) -> str:
    global _counter
    _counter += 1
    return f"{prefix}-{_counter}"


def read_markup(filename: str) -> str:
    text = (CANDIDATES / filename).read_text(encoding="utf-8")
    inner = re.search(r"<svg\b[^>]*>(.*)</svg>", text, re.S)
    if not inner:
        raise SystemExit(f"cannot parse {filename}")
    markup = re.sub(r"<!--.*?-->", "", inner.group(1), flags=re.S).strip()
    markup = markup.replace(SEED, "currentColor")
    return markup


def clip_for(mask: str, cid: str) -> tuple[str, str]:
    if mask == "circle":
        shape = '<circle cx="54" cy="54" r="54"/>'
    elif mask == "rounded":
        shape = '<rect x="0" y="0" width="108" height="108" rx="25"/>'
    elif mask == "drop":
        shape = (
            '<path d="M54 2C54 2 12 49 12 69C12 90 30 106 54 106'
            'C78 106 96 90 96 69C96 49 54 2 54 2Z"/>'
        )
    else:
        raise ValueError(mask)
    return f'<clipPath id="{cid}">{shape}</clipPath>', cid


def mask_tile(markup: str, mask: str, theme: str, size: int) -> str:
    cid = next_id("clip")
    defs, cid = clip_for(mask, cid)
    bg = LIGHT_BG if theme == "light" else DARK_BG
    mark = LIGHT_MARK if theme == "light" else DARK_MARK
    return f"""
    <svg class="mask-icon" width="{size}" height="{size}" viewBox="0 0 108 108" aria-hidden="true">
      <defs>{defs}</defs>
      <g clip-path="url(#{cid})">
        <rect width="108" height="108" fill="{bg}"/>
        <g style="color:{mark}">{markup}</g>
      </g>
    </svg>"""


def size_tile(markup: str, theme: str, size: int) -> str:
    cid = next_id("clip")
    defs, cid = clip_for("rounded", cid)
    bg = LIGHT_BG if theme == "light" else DARK_BG
    mark = LIGHT_MARK if theme == "light" else DARK_MARK
    return f"""
    <div class="size-item">
      <svg width="{size}" height="{size}" viewBox="0 0 108 108" aria-hidden="true">
        <defs>{defs}</defs>
        <g clip-path="url(#{cid})">
          <rect width="108" height="108" fill="{bg}"/>
          <g style="color:{mark}">{markup}</g>
        </g>
      </svg>
      <span class="micro">{size}</span>
    </div>"""


def mono_tile(markup: str, theme: str) -> str:
    bg = "#F8FBFB" if theme == "light" else "#101719"
    mark = "#101719" if theme == "light" else "#FFFFFF"
    return f"""
    <svg width="48" height="48" viewBox="0 0 108 108" aria-hidden="true">
      <rect width="108" height="108" rx="24" fill="{bg}"/>
      <g style="color:{mark}">{markup}</g>
    </svg>"""


def notification_glyph(markup: str, size: int) -> str:
    return f"""
    <svg width="{size}" height="{size}" viewBox="0 0 108 108" aria-hidden="true">
      <g style="color:#FFFFFF">{markup}</g>
    </svg>"""


def safe_zone(markup: str) -> str:
    return f"""
    <svg class="safe-svg" width="112" height="112" viewBox="0 0 108 108" aria-hidden="true">
      <rect x="0.5" y="0.5" width="107" height="107" rx="24"
            fill="#F8FBFB" stroke="{LINE}"/>
      <circle cx="54" cy="54" r="33" fill="none" stroke="#9DB7BD"
              stroke-width="0.8" stroke-dasharray="2 3"/>
      <g style="color:{SEED}">{markup}</g>
    </svg>"""


def build_html(marks: dict[str, str]) -> str:
    rows = []
    for key, letter, name, desc, role, filename in CANDIDATE_META:
        markup = marks[key]
        light_masks = "".join(
            f'<div class="mask-cell">{mask_tile(markup, m, "light", 122)}'
            f'<span class="micro">{MASK_NAMES[m]}</span></div>'
            for m in ("circle", "rounded", "drop")
        )
        dark_masks = "".join(
            f'<div class="mask-cell">{mask_tile(markup, m, "dark", 122)}</div>'
            for m in ("circle", "rounded", "drop")
        )
        light_sizes = "".join(size_tile(markup, "light", s) for s in (192, 72, 48))
        dark_sizes = "".join(size_tile(markup, "dark", s) for s in (192, 72, 48))
        rows.append(f"""
        <section class="row">
          <div class="identity">
            <div class="letter">{letter}</div>
            <h2>{name}</h2>
            <p class="concept">{desc}</p>
            <p class="role">{role}</p>
            <code>{filename}</code>
          </div>

          <div class="block">
            <div class="label">遮罩 · 浅色背景</div>
            <div class="mask-row">{light_masks}</div>
          </div>

          <div class="block">
            <div class="label">遮罩 · 深色背景</div>
            <div class="mask-row">{dark_masks}</div>
          </div>

          <div class="block">
            <div class="label">尺寸 · 浅色 / 深色</div>
            <div class="size-strip">{light_sizes}</div>
            <div class="size-strip dark">{dark_sizes}</div>
          </div>

          <div class="block aside">
            <div class="label">单色 · 48px</div>
            <div class="mono-row">{mono_tile(markup, "light")}{mono_tile(markup, "dark")}</div>
            <div class="label">通知栏 · 纯白剪影</div>
            <div class="notif-bar">
              <span class="notif-icon">{notification_glyph(markup, 24)}</span>
              <span class="notif-icon">{notification_glyph(markup, 48)}</span>
            </div>
            <div class="label">安全区 · 66dp</div>
            {safe_zone(markup)}
          </div>
        </section>""")

    return f"""<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<title>F6 logo candidates</title>
<style>
  @page {{ size: 1800px 1800px; margin: 0; }}
  * {{ box-sizing: border-box; }}
  html, body {{ margin: 0; padding: 0; background: #FFFFFF; }}
  body {{
    color: {INK};
    font-family: "Segoe UI", "Microsoft YaHei", "PingFang SC", sans-serif;
    -webkit-font-smoothing: antialiased;
  }}
  .board {{
    width: 1800px;
    padding: 42px 48px 38px;
    background: {BOARD};
  }}
  header {{ display: flex; align-items: flex-end; justify-content: space-between; gap: 32px; }}
  h1 {{ margin: 0; font-size: 30px; line-height: 1.1; font-weight: 650; letter-spacing: -0.3px; }}
  .sub {{ margin: 10px 0 0; color: {MUTED}; font-size: 14px; line-height: 1.5; }}
  .seed {{
    display: flex; align-items: center; gap: 10px; color: {MUTED};
    font-size: 12px; white-space: nowrap; padding-bottom: 4px;
  }}
  .chip {{ width: 28px; height: 28px; border-radius: 9px; background: {SEED}; }}
  .legend {{
    margin-top: 22px; padding: 12px 16px; border: 1px solid {LINE}; border-radius: 14px;
    color: {MUTED}; font-size: 12px; display: flex; gap: 26px;
  }}
  .row {{
    display: grid;
    grid-template-columns: 190px 408px 408px 350px 250px;
    gap: 18px;
    padding: 24px 0 22px;
    border-top: 1px solid {LINE};
  }}
  .row:first-of-type {{ margin-top: 24px; }}
  .identity {{ padding-top: 2px; }}
  .letter {{
    width: 44px; height: 44px; border-radius: 14px; display: grid; place-items: center;
    background: {SEED}; color: #FFFFFF; font-size: 24px; font-weight: 650;
  }}
  h2 {{ margin: 12px 0 0; font-size: 24px; line-height: 1.2; font-weight: 650; }}
  .concept {{ margin: 5px 0 0; font-size: 14px; line-height: 1.5; color: {INK}; }}
  .role {{ margin: 6px 0 0; font-size: 12px; color: {MUTED}; }}
  code {{
    display: inline-block; margin-top: 18px; font-family: Consolas, monospace;
    font-size: 11px; color: {MUTED}; background: #FFFFFF;
    border: 1px solid {LINE}; border-radius: 7px; padding: 5px 7px;
  }}
  .block {{ min-width: 0; }}
  .label {{
    font-size: 11px; letter-spacing: 0.02em; color: {MUTED};
    margin: 0 0 9px; font-weight: 600;
  }}
  .mask-row {{ display: grid; grid-template-columns: repeat(3, 122px); gap: 9px; }}
  .mask-cell {{ display: flex; flex-direction: column; align-items: center; gap: 5px; }}
  .mask-icon {{ display: block; }}
  .micro {{ font-size: 10px; color: {MUTED}; line-height: 1.2; }}
  .size-strip {{
    height: 204px; display: flex; align-items: flex-end; gap: 10px;
    padding: 0 0 4px;
  }}
  .size-strip.dark {{ margin-top: 6px; }}
  .size-item {{ display: flex; flex-direction: column; align-items: flex-start; gap: 4px; }}
  .size-item svg {{ display: block; }}
  .mono-row {{ display: flex; gap: 8px; }}
  .notif-bar {{
    height: 56px; display: flex; align-items: center; gap: 16px;
    padding: 0 16px; border-radius: 16px; background: #1E262B;
  }}
  .notif-icon {{ display: flex; align-items: center; }}
  .notif-icon svg {{ display: block; }}
  .safe-svg {{ display: block; }}
  .aside .label:not(:first-child) {{ margin-top: 15px; }}
  .aside .label {{ margin-bottom: 7px; }}
  footer {{
    border-top: 1px solid {LINE}; margin-top: 4px; padding-top: 14px;
    color: {MUTED}; font-size: 11px; display: flex; justify-content: space-between;
  }}
</style>
</head>
<body>
<div class="board">
  <header>
    <div>
      <h1>F6 · 应用标识候选</h1>
      <p class="sub">步骤 1：3 个概念方向 · 108dp 画布 / 66dp 安全区 · 图形本身无文字</p>
    </div>
    <div class="seed"><span class="chip"></span>种子色 {SEED}</div>
  </header>
  <div class="legend">
    <span>遮罩：圆形 / 圆角方形 / 水滴形</span>
    <span>尺寸：48 / 72 / 192 px（实际像素）</span>
    <span>浅色 / 深色 / 单色 / 通知剪影</span>
  </div>
  {''.join(rows)}
  <footer><span>候选源：docs/logo/candidates/*.svg</span><span>步骤 1 / 等待选择</span></footer>
</div>
</body>
</html>
"""


def find_edge() -> str:
    candidates = [
        r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
    ]
    for candidate in candidates:
        if Path(candidate).exists():
            return candidate
    raise SystemExit("Edge not found; pass --edge")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--edge", default=None)
    parser.add_argument("--html-only", action="store_true")
    args = parser.parse_args()

    marks = {key: read_markup(filename) for key, _, _, _, _, filename in CANDIDATE_META}
    html = build_html(marks)
    if args.html_only:
        print(html)
        return

    edge = args.edge or find_edge()
    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        html_path = tmp_path / "preview.html"
        raw_path = tmp_path / "preview-raw.png"
        html_path.write_text(html, encoding="utf-8")
        command = [
            edge,
            "--headless=new",
            "--disable-gpu",
            "--hide-scrollbars",
            "--no-first-run",
            "--disable-extensions",
            "--force-device-scale-factor=1",
            "--window-size=1800,1900",
            "--virtual-time-budget=2500",
            f"--user-data-dir={tmp_path / 'profile'}",
            f"--screenshot={raw_path}",
            html_path.as_uri(),
        ]
        result = subprocess.run(command, text=True, capture_output=True)
        if not raw_path.exists():
            raise SystemExit(
                "screenshot failed\n" + result.stdout[-2000:] + result.stderr[-2000:]
            )
        image = Image.open(raw_path).convert("RGB")
        # The board is full-bleed width; the area below it is white.
        white = Image.new("RGB", image.size, (255, 255, 255))
        diff = ImageChops.difference(image, white)
        bbox = diff.getbbox()
        if not bbox:
            raise SystemExit("empty screenshot")
        board = image.crop((0, 0, image.width, bbox[3]))
        board.save(OUT, optimize=True)
        print(f"wrote {OUT} ({board.width}x{board.height})")


if __name__ == "__main__":
    main()
