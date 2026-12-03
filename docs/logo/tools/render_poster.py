#!/usr/bin/env python3
"""Compose a 1024px exploration SVG onto a 1200px paper poster.

The source stays editable: this script only adds the warm paper and the hairline
ring, then screenshots the composition with Edge.
"""

from __future__ import annotations

import argparse
import re
import subprocess
import tempfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
PAPER = "#F4EFE3"
ACCENT = "#0097A7"
DEFAULT_SVG = ROOT / "docs" / "logo" / "explorations" / "bowl-drop.svg"


def find_edge() -> str:
    for path in (
        r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
    ):
        if Path(path).exists():
            return path
    raise SystemExit("Edge not found; pass --edge")


def build_poster(inner: str) -> str:
    return f"""<!doctype html>
<meta charset="utf-8">
<style>
  * {{ margin: 0; padding: 0; box-sizing: border-box; }}
  html, body {{ width: 1200px; height: 1200px; overflow: hidden; background: {PAPER}; }}
</style>
<svg width="1200" height="1200" viewBox="0 0 1200 1200"
     xmlns="http://www.w3.org/2000/svg">
  <rect width="1200" height="1200" fill="{PAPER}"/>
  <circle cx="600" cy="600" r="470" fill="none"
          stroke="{ACCENT}" stroke-width="1.6" opacity="0.22"/>
  <g transform="translate(88 88)">{inner}</g>
</svg>"""


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--svg", type=Path, default=DEFAULT_SVG)
    parser.add_argument("--out", type=Path, default=None)
    parser.add_argument("--edge", default=None)
    args = parser.parse_args()

    source = args.svg.read_text(encoding="utf-8")
    match = re.search(r"<svg\b[^>]*>(.*)</svg>", source, re.S)
    if not match:
        raise SystemExit(f"cannot parse {args.svg}")
    inner = re.sub(r"<!--.*?-->", "", match.group(1), flags=re.S).strip()

    out = args.out or args.svg.with_suffix(".png")
    edge = args.edge or find_edge()
    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        html = tmp_path / "poster.html"
        png = tmp_path / "poster.png"
        html.write_text(build_poster(inner), encoding="utf-8")
        command = [
            edge,
            "--headless=new",
            "--disable-gpu",
            "--hide-scrollbars",
            "--no-first-run",
            "--disable-extensions",
            "--force-device-scale-factor=1",
            "--window-size=1200,1200",
            "--virtual-time-budget=1500",
            f"--user-data-dir={tmp_path / 'profile'}",
            f"--screenshot={png}",
            html.as_uri(),
        ]
        result = subprocess.run(command, text=True, capture_output=True)
        if not png.exists():
            raise SystemExit(
                "screenshot failed\n" + result.stdout[-2000:] + result.stderr[-2000:]
            )
        image = Image.open(png).convert("RGB")
        out.parent.mkdir(parents=True, exist_ok=True)
        image.save(out, optimize=True)
        print(f"wrote {out} ({image.width}x{image.height})")


if __name__ == "__main__":
    main()
