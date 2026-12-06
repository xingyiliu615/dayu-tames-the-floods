#!/usr/bin/env python3
"""Export the user-supplied seigaiha water-drop logo to every Android target.

Source of truth: docs/logo/source/dayu-4-seigaiha.svg (1024 x 1024, provided by
the project owner).  The script only crops/recolours; it never redraws the mark.

Outputs
-------
docs/logo/logo-512.png                  full icon (README)
docs/logo/logo-mark.png                  dark square + large mark (about page)
flutter_app/assets/logo/logo-mark.png    in-app asset
android/.../drawable-xxxhdpi/ic_launcher_foreground.png
                                         108dp @4x transparent drop (adaptive icon/splash)
android/.../drawable/ic_launcher_monochrome.xml
android/.../drawable/ic_logo_mark.xml    24dp white drop (tile/widget)
android/.../drawable/ic_water_drop.xml   24dp white drop (notification)
docs/logo/logo-512.svg / logo-mark.svg   source copies for documentation
"""

from __future__ import annotations

import argparse
import re
import shutil
import subprocess
import tempfile
import time
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
SOURCE = ROOT / "docs" / "logo" / "source" / "dayu-4-seigaiha.svg"
RES = ROOT / "flutter_app" / "android" / "app" / "src" / "main" / "res"
DRAWABLE = RES / "drawable"
DRAWABLE_XXXHDPI = RES / "drawable-xxxhdpi"
ASSET = ROOT / "flutter_app" / "assets" / "logo" / "logo-mark.png"

FULL_512 = ROOT / "docs" / "logo" / "logo-512.png"
MARK_512 = ROOT / "docs" / "logo" / "logo-mark.png"

NAVY = "#0A1B3D"

# Drop outline from the source SVG, in the source group's local coordinates.
DROP_PATH = (
    "M0 -230 C0 -230 -150 -50 -150 60 C-150 143 -83 210 0 210 "
    "C83 210 150 143 150 60 C150 -50 0 -230 0 -230 Z"
)
DROP_WIDTH = 300.0
DROP_HEIGHT = 440.0

NUMBER = re.compile(r"[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?")


def find_edge(explicit: str | None = None) -> str:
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


def render(svg_text: str, size: int, out: Path, edge: str) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        page = tmp_path / "page.html"
        png = tmp_path / "page.png"
        page.write_text(
            "<!doctype html><meta charset=\"utf-8\">"
            "<style>html,body{margin:0;padding:0;width:100%;height:100%;"
            "overflow:hidden;background:transparent}svg{display:block}</style>"
            + svg_text,
            encoding="utf-8",
        )
        command = [
            edge,
            "--headless=new",
            "--disable-gpu",
            "--hide-scrollbars",
            "--no-first-run",
            "--disable-extensions",
            "--default-background-color=00000000",
            "--force-device-scale-factor=1",
            f"--window-size={size},{size}",
            "--virtual-time-budget=1200",
            f"--user-data-dir={tmp_path / 'profile'}",
            f"--screenshot={png}",
            page.as_uri(),
        ]
        result = subprocess.run(command, text=True, capture_output=True)
        for _ in range(30):
            if png.exists() and png.stat().st_size > 0:
                break
            time.sleep(0.1)
        if not png.exists():
            raise SystemExit(
                "screenshot failed\n" + result.stdout[-2000:] + result.stderr[-2000:]
            )
        out.parent.mkdir(parents=True, exist_ok=True)
        Image.open(png).convert("RGBA").save(out, optimize=True)
        print(f"wrote {out} ({out.stat().st_size} bytes)")


def source_without_background() -> str:
    text = SOURCE.read_text(encoding="utf-8")
    text = re.sub(
        r'<rect width="1024" height="1024" fill="url\(#bg\)"/>',
        "",
        text,
    )
    text = re.sub(
        r'<ellipse cx="512" cy="776"[^>]*filter="url\(#blur\)"/>',
        "",
        text,
    )
    return text


def to_svg_512(text: str) -> str:
    return text.replace('width="1024" height="1024"', 'width="512" height="512"', 1)


def crop_mark(image: Image.Image) -> Image.Image:
    box = image.getchannel("A").getbbox()
    if box is None:
        raise SystemExit("transparent logo has no visible pixels")
    return image.crop(box)


def mark_on_square(mark: Image.Image, size: int, background: str, target_ratio: float) -> Image.Image:
    canvas = Image.new("RGBA", (size, size), background)
    target_height = int(size * target_ratio)
    scale = target_height / mark.height
    resized = mark.resize(
        (max(1, round(mark.width * scale)), target_height),
        Image.Resampling.LANCZOS,
    )
    canvas.alpha_composite(
        resized,
        ((size - resized.width) // 2, (size - resized.height) // 2),
    )
    return canvas


def foreground_432(mark: Image.Image) -> Image.Image:
    # 108dp @4x = 432px; ink height 50dp = 200px (<=52dp, centred in the safe zone).
    canvas = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    target_height = 200
    scale = target_height / mark.height
    resized = mark.resize(
        (max(1, round(mark.width * scale)), target_height),
        Image.Resampling.LANCZOS,
    )
    canvas.alpha_composite(
        resized,
        ((432 - resized.width) // 2, (432 - resized.height) // 2),
    )
    return canvas


def fmt(value: float) -> str:
    text = f"{value:.3f}".rstrip("0").rstrip(".")
    return "0" if text in ("", "-0") else text


def transform_drop_path(path: str, scale: float, cx: float, cy: float) -> str:
    tokens = re.findall(r"[A-Za-z]|" + NUMBER.pattern, path)
    out: list[str] = []
    i = 0
    command = ""

    def number() -> float:
        nonlocal i
        value = float(tokens[i])
        i += 1
        return value

    def pair() -> str:
        x = number()
        y = number()
        return f"{fmt(cx + x * scale)} {fmt(cy + y * scale)}"

    while i < len(tokens):
        token = tokens[i]
        if token.isalpha():
            command = token.upper()
            i += 1
            if command == "Z":
                out.append("Z")
                continue
        if command == "M":
            out.append("M")
            out.append(pair())
        elif command == "C":
            out.append("C")
            for _ in range(3):
                out.append(pair())
        else:
            raise SystemExit(f"unsupported path command {command}")
    return " ".join(out)


def android_vector(mark_path: str, viewport: int, mark_height: float) -> str:
    scale = mark_height / DROP_HEIGHT
    return f"""<?xml version="1.0" encoding="utf-8"?>
<!-- Generated by docs/logo/tools/export_seigaiha_logo.py from
     docs/logo/source/dayu-4-seigaiha.svg; do not edit by hand. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="{viewport}dp"
    android:height="{viewport}dp"
    android:viewportWidth="{viewport}"
    android:viewportHeight="{viewport}">
    <path
        android:fillColor="#FFFFFF"
        android:pathData="{mark_path}" />
</vector>
"""


def write_android_vectors() -> None:
    # The source drop outline is vertically asymmetric (bbox y -230..210, centre -10),
    # so shift the transform origin to keep the ink's bounding box centred.
    fg_scale = 50.0 / DROP_HEIGHT
    fg_path = transform_drop_path(
        DROP_PATH, fg_scale, 54.0, 54.0 + 10.0 * fg_scale
    )
    DRAWABLE.mkdir(parents=True, exist_ok=True)
    (DRAWABLE / "ic_launcher_monochrome.xml").write_text(
        android_vector(fg_path, 108, 50.0), encoding="utf-8"
    )
    small_scale = 20.0 / DROP_HEIGHT
    small = transform_drop_path(
        DROP_PATH, small_scale, 12.0, 12.0 + 10.0 * small_scale
    )
    for name in ("ic_logo_mark.xml", "ic_water_drop.xml"):
        (DRAWABLE / name).write_text(
            android_vector(small, 24, 20.0), encoding="utf-8"
        )
    # The adaptive foreground is a PNG (the seigaiha pattern is a raster-friendly
    # illustration); keep the resource name referenced by the adaptive icon.
    legacy = DRAWABLE / "ic_launcher_foreground.xml"
    if legacy.exists():
        legacy.unlink()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--edge", default=None)
    args = parser.parse_args()
    edge = args.edge or find_edge()

    source = SOURCE.read_text(encoding="utf-8")
    FULL_512.parent.mkdir(parents=True, exist_ok=True)
    render(to_svg_512(source), 512, FULL_512, edge)

    transparent = source_without_background()
    tmp_mark = Path(tempfile.mkdtemp()) / "mark.png"
    try:
        render(transparent, 1024, tmp_mark, edge)
        mark = crop_mark(Image.open(tmp_mark).convert("RGBA"))
    finally:
        shutil.rmtree(tmp_mark.parent, ignore_errors=True)

    MARK_512.parent.mkdir(parents=True, exist_ok=True)
    mark_on_square(mark, 512, NAVY, 0.90).save(MARK_512, optimize=True)
    print(f"wrote {MARK_512}")

    ASSET.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(MARK_512, ASSET)

    DRAWABLE_XXXHDPI.mkdir(parents=True, exist_ok=True)
    foreground_432(mark).save(
        DRAWABLE_XXXHDPI / "ic_launcher_foreground.png", optimize=True
    )
    print(f"wrote {DRAWABLE_XXXHDPI / 'ic_launcher_foreground.png'}")

    # Widget preview needs a small solid silhouette; the full illustration would
    # disappear at 20dp.  Keep it derived from the same mark alpha.
    silhouette = Image.new("RGBA", mark.size, (0, 0, 0, 0))
    silhouette.paste((23, 28, 30, 255), mask=mark.getchannel("A"))
    silhouette.save(ROOT / "docs" / "logo" / "icon-silhouette.png", optimize=True)

    # Documentation copies: keep the original artwork editable.
    (ROOT / "docs" / "logo" / "logo-512.svg").write_text(
        to_svg_512(source), encoding="utf-8"
    )
    (ROOT / "docs" / "logo" / "logo-mark.svg").write_text(
        to_svg_512(source), encoding="utf-8"
    )

    write_android_vectors()
    print("wrote Android vectors")


if __name__ == "__main__":
    main()
