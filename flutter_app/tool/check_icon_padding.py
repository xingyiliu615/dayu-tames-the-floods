#!/usr/bin/env python3
"""Measure the launcher/splash icon padding from the generated Android vectors.

Why this exists
---------------
The F6 logo is fully vector.  A vector can look "centred" in the editor while its
ink still touches the adaptive-icon mask, or while the splash icon is scaled up
by the system.  This script rasterises the two generated layers (foreground and
monochrome), measures the real pixel bounding box, and asserts:

  * adaptive icon (108dp canvas): ink bbox <= 52 x 52 dp and centred at 54,54;
  * the ink also stays inside the 66dp safe circle (radius 33dp);
  * Android 12+ splash icon: ink <= 70% of the icon circle diameter, for both
    documented canvases (240dp/160dp with background, 288dp/192dp without).

It reads the XML that `export_logo.py` writes; it never edits generated files.

Usage:
    python flutter_app/tool/check_icon_padding.py [--edge PATH]
"""

from __future__ import annotations

import argparse
import math
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
RES = ROOT / "flutter_app" / "android" / "app" / "src" / "main" / "res"
FG_XML = RES / "drawable" / "ic_launcher_foreground.xml"
MONO_XML = RES / "drawable" / "ic_launcher_monochrome.xml"
ANDROID = "{http://schemas.android.com/apk/res/android}"

CANVAS_DP = 108.0
MAX_BOX_DP = 52.0
SAFE_RADIUS_DP = 33.0
CENTER_DP = CANVAS_DP / 2
PX_PER_DP = 10
SIZE_PX = int(CANVAS_DP * PX_PER_DP)

# Android 12+ splash screen: (label, canvas dp, icon circle dp).
SPLASH_CASES = (
    ("with icon background", 240.0, 160.0),
    ("without icon background", 288.0, 192.0),
)
SPLASH_MAX_RATIO = 0.70

MAGENTA = (255, 0, 255)
BG_TOLERANCE = 30.0


def find_edge(explicit: str | None) -> str:
    if explicit:
        return explicit
    for candidate in (
        r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
        "/usr/bin/microsoft-edge",
        "/usr/bin/google-chrome",
    ):
        if Path(candidate).exists():
            return candidate
    raise SystemExit("Edge/Chrome not found; pass --edge")


def android_colour(value: str) -> str:
    value = value.strip()
    if len(value) == 9:  # #AARRGGBB -> #RRGGBB + alpha
        return "#" + value[3:]
    return value


def read_vector(path: Path) -> tuple[list[dict], float]:
    root = ET.parse(path).getroot()
    width = float(root.attrib.get(f"{ANDROID}width", "0").removesuffix("dp"))
    viewport = float(root.attrib.get(f"{ANDROID}viewportWidth", "0"))
    if abs(width - CANVAS_DP) > 1e-6 or abs(viewport - CANVAS_DP) > 1e-6:
        raise SystemExit(f"{path.name}: expected 108dp/108 viewport, got {width}/{viewport}")

    paths = []
    for node in root.iter("path"):
        paths.append(
            {
                "d": node.attrib[f"{ANDROID}pathData"],
                "fill": android_colour(node.attrib.get(f"{ANDROID}fillColor", "#000000")),
                "alpha": float(node.attrib.get(f"{ANDROID}fillAlpha", "1")),
            }
        )
    if not paths:
        raise SystemExit(f"{path.name}: no <path> elements")
    return paths, viewport


def vector_svg(paths: list[dict], viewport: float) -> str:
    body = "\n".join(
        f'<path fill="{item["fill"]}" fill-opacity="{item["alpha"]:g}" d="{item["d"]}" />'
        for item in paths
    )
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{SIZE_PX}" height="{SIZE_PX}" '
        f'viewBox="0 0 {viewport:g} {viewport:g}">'
        f'<rect width="{viewport:g}" height="{viewport:g}" fill="#FF00FF" />'
        f"{body}</svg>"
    )


def render_png(paths: list[dict], viewport: float, edge: str) -> Image.Image:
    html = (
        "<!doctype html><meta charset=\"utf-8\">"
        "<style>html,body{margin:0;padding:0;width:100%;height:100%;overflow:hidden;"
        "background:#FF00FF}svg{display:block}</style>"
        + vector_svg(paths, viewport)
    )
    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        page = tmp_path / "page.html"
        png = tmp_path / "page.png"
        page.write_text(html, encoding="utf-8")
        command = [
            edge,
            "--headless=new",
            "--disable-gpu",
            "--hide-scrollbars",
            "--no-first-run",
            "--disable-extensions",
            "--force-device-scale-factor=1",
            f"--window-size={SIZE_PX},{SIZE_PX}",
            "--virtual-time-budget=800",
            f"--user-data-dir={tmp_path / 'profile'}",
            f"--screenshot={png}",
            page.as_uri(),
        ]
        result = subprocess.run(command, text=True, capture_output=True)
        if not png.exists():
            raise SystemExit("screenshot failed\n" + result.stdout[-2000:] + result.stderr[-2000:])
        return Image.open(png).convert("RGB")


def measure(image: Image.Image) -> dict:
    if image.size != (SIZE_PX, SIZE_PX):
        raise SystemExit(f"unexpected screenshot size {image.size}")

    pixels = image.load()
    min_x = min_y = SIZE_PX
    max_x = max_y = -1
    max_radius_px = 0.0
    centre_px = CENTER_DP * PX_PER_DP

    for y in range(SIZE_PX):
        for x in range(SIZE_PX):
            r, g, b = pixels[x, y]
            if (r - MAGENTA[0]) ** 2 + (g - MAGENTA[1]) ** 2 + (b - MAGENTA[2]) ** 2 <= BG_TOLERANCE**2:
                continue
            if x < min_x:
                min_x = x
            if x > max_x:
                max_x = x
            if y < min_y:
                min_y = y
            if y > max_y:
                max_y = y
            radius = math.hypot(x + 0.5 - centre_px, y + 0.5 - centre_px) / PX_PER_DP
            if radius > max_radius_px:
                max_radius_px = radius

    if max_x < 0:
        raise SystemExit("no ink pixels found")

    width = (max_x - min_x + 1) / PX_PER_DP
    height = (max_y - min_y + 1) / PX_PER_DP
    centre_x = (min_x + max_x + 1) / 2 / PX_PER_DP
    centre_y = (min_y + max_y + 1) / 2 / PX_PER_DP
    return {
        "width": width,
        "height": height,
        "centre_x": centre_x,
        "centre_y": centre_y,
        "max_radius": max_radius_px,
    }


def assert_layer(label: str, result: dict) -> None:
    print(
        f"{label}: bbox {result['width']:.2f} x {result['height']:.2f} dp, "
        f"centre ({result['centre_x']:.2f}, {result['centre_y']:.2f}) dp, "
        f"max radius {result['max_radius']:.2f} dp"
    )
    problems = []
    if result["width"] > MAX_BOX_DP + 0.15:
        problems.append(f"width {result['width']:.2f} > {MAX_BOX_DP:.0f}dp")
    if result["height"] > MAX_BOX_DP + 0.15:
        problems.append(f"height {result['height']:.2f} > {MAX_BOX_DP:.0f}dp")
    if abs(result["centre_x"] - CENTER_DP) > 0.6:
        problems.append(f"centre x {result['centre_x']:.2f} != {CENTER_DP:.0f}")
    if abs(result["centre_y"] - CENTER_DP) > 0.6:
        problems.append(f"centre y {result['centre_y']:.2f} != {CENTER_DP:.0f}")
    if result["max_radius"] > SAFE_RADIUS_DP + 0.15:
        problems.append(f"max radius {result['max_radius']:.2f} > {SAFE_RADIUS_DP:.0f}dp")
    if problems:
        raise SystemExit(f"{label}: FAIL: " + "; ".join(problems))


def assert_splash(result: dict) -> None:
    for label, canvas_dp, circle_dp in SPLASH_CASES:
        scale = canvas_dp / CANVAS_DP
        ink = max(result["width"], result["height"]) * scale
        ratio = ink / circle_dp
        print(
            f"splash {label}: canvas {canvas_dp:.0f}dp, circle {circle_dp:.0f}dp, "
            f"ink {ink:.2f}dp ({ratio * 100:.2f}% of diameter)"
        )
        if ratio > SPLASH_MAX_RATIO + 0.002:
            raise SystemExit(
                f"splash {label}: FAIL: {ratio * 100:.2f}% > {SPLASH_MAX_RATIO * 100:.0f}%"
            )


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--edge", default=None)
    args = parser.parse_args()
    edge = find_edge(args.edge)

    if not FG_XML.exists() or not MONO_XML.exists():
        raise SystemExit("generated vectors missing; run docs/logo/tools/export_logo.py first")

    foreground_paths, foreground_viewport = read_vector(FG_XML)
    mono_paths, mono_viewport = read_vector(MONO_XML)

    assert_layer("foreground", measure(render_png(foreground_paths, foreground_viewport, edge)))
    assert_layer("monochrome", measure(render_png(mono_paths, mono_viewport, edge)))
    splash = measure(render_png(foreground_paths, foreground_viewport, edge))
    assert_splash(splash)
    print("OK: icon padding within limits")


if __name__ == "__main__":
    main()
