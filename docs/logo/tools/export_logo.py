#!/usr/bin/env python3
"""Export the selected bowl-and-drop logo into every Android / Flutter target.

Source of truth: docs/logo/explorations/bowl-drop.svg (1024 x 1024, editable).
This script only transforms coordinates and assigns role colours; it never
introduces a bitmap as the only source.

Outputs
-------
docs/logo/logo-mark.svg / .png          512 square, paper + mark (in-app/about)
docs/logo/logo-512.svg / .png           512 square, paper + ring + mark (README)
flutter_app/assets/logo/logo-mark.png   in-app asset
android/.../ic_launcher_foreground.xml  108dp, paper bowl + light drop (mark <=52dp)
android/.../ic_launcher_monochrome.xml  108dp, white bowl + drop silhouette (mark <=52dp)
android/.../ic_logo_mark.xml            24dp, white bowl + drop (tile/widget)

The launcher mark size is read from bowl-drop.svg's data-icon-mark-size attribute.
50dp keeps the rendered bounding box around 50.0 x 48.8dp inside the 108dp
adaptive-icon canvas, and the same drawable is used by the splash screen, where
it occupies about 69.4% of the 160dp/192dp icon circle (Android 12+ spec).
"""

from __future__ import annotations

import argparse
import re
import subprocess
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
if (ROOT / "docs" / "logo" / "source" / "dayu-4-seigaiha.svg").exists():
    raise SystemExit(
        "P15 已改用 docs/logo/source/dayu-4-seigaiha.svg；"
        "请运行 docs/logo/tools/export_seigaiha_logo.py，旧导出脚本保留仅作历史参考。"
    )
SOURCE = ROOT / "docs" / "logo" / "explorations" / "bowl-drop.svg"
LOGO_MARK_SVG = ROOT / "docs" / "logo" / "logo-mark.svg"
LOGO_MARK_PNG = ROOT / "docs" / "logo" / "logo-mark.png"
LOGO_512_SVG = ROOT / "docs" / "logo" / "logo-512.svg"
LOGO_512_PNG = ROOT / "docs" / "logo" / "logo-512.png"
FLUTTER_ASSET = ROOT / "flutter_app" / "assets" / "logo" / "logo-mark.png"

RES = ROOT / "flutter_app" / "android" / "app" / "src" / "main" / "res"
FG_XML = RES / "drawable" / "ic_launcher_foreground.xml"
MONO_XML = RES / "drawable" / "ic_launcher_monochrome.xml"
TILE_XML = RES / "drawable" / "ic_logo_mark.xml"

PAPER = "#F4EFE3"
BOWL = "#00677D"
BOWL_INNER = "#00363F"
DROP = "#0097A7"
DROP_LIGHT = "#7FE0EC"
RING = "#0097A7"

# Mark bounding box in the original 1024 source (before its group translate).
MARK_LEFT, MARK_TOP, MARK_RIGHT, MARK_BOTTOM = 390.0, 440.0, 810.0, 850.0
MARK_W = MARK_RIGHT - MARK_LEFT
MARK_H = MARK_BOTTOM - MARK_TOP
MARK_CX = (MARK_LEFT + MARK_RIGHT) / 2
MARK_CY = (MARK_TOP + MARK_BOTTOM) / 2

NS = "{http://www.w3.org/2000/svg}"
NUMBER = re.compile(r"[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?")


def parse_shapes() -> list[dict]:
    """Read the five visible shapes from the editable source, in paint order."""
    tree = ET.parse(SOURCE)
    group = tree.getroot().find(f"{NS}g")
    if group is None:
        raise SystemExit("source group not found")
    shapes: list[dict] = []
    for child in list(group):
        if child.tag == f"{NS}path":
            shapes.append(
                {
                    "kind": "path",
                    "d": child.attrib["d"],
                    "fill": child.attrib.get("fill", ""),
                    "opacity": float(child.attrib.get("opacity", "1")),
                }
            )
        elif child.tag == f"{NS}ellipse":
            shapes.append(
                {
                    "kind": "ellipse",
                    "cx": float(child.attrib["cx"]),
                    "cy": float(child.attrib["cy"]),
                    "rx": float(child.attrib["rx"]),
                    "ry": float(child.attrib["ry"]),
                    "fill": child.attrib.get("fill", ""),
                    "opacity": float(child.attrib.get("opacity", "1")),
                }
            )
    roles = ["body", "rim", "inner", "foot", "drop", "highlight"]
    if len(shapes) != len(roles):
        raise SystemExit(f"expected {len(roles)} shapes, got {len(shapes)}")
    for role, shape in zip(roles, shapes):
        shape["role"] = role
    return shapes


def icon_mark_size() -> float:
    """Read the launcher mark width (dp) from the editable SVG source."""
    root = ET.parse(SOURCE).getroot()
    raw = root.attrib.get("data-icon-mark-size", "66")
    try:
        value = float(raw)
    except ValueError as exc:
        raise SystemExit(f"invalid data-icon-mark-size: {raw!r}") from exc
    if not 40.0 <= value <= 66.0:
        raise SystemExit(f"data-icon-mark-size out of range: {value}")
    return value


def fmt(value: float) -> str:
    text = f"{value:.3f}".rstrip("0").rstrip(".")
    return "0" if text in ("", "-0") else text


def transform_path(d: str, s: float, ox: float, oy: float) -> str:
    tokens = re.findall(r"[A-Za-z]|" + NUMBER.pattern, d)
    out: list[str] = []
    i = 0
    command = ""

    def number() -> float:
        nonlocal i
        value = float(tokens[i])
        i += 1
        return value

    def xy_pair() -> str:
        x = number()
        y = number()
        return f"{fmt(ox + x * s)} {fmt(oy + y * s)}"

    while i < len(tokens):
        token = tokens[i]
        if token.isalpha():
            command = token
            i += 1
            if command in ("Z", "z"):
                out.append("Z")
                continue
        if command in ("M", "L"):
            out.append(command)
            while i < len(tokens) and not tokens[i].isalpha():
                out.append(xy_pair())
                # Subsequent pairs in a moveto are lineto; we only use one.
                if command == "M" and i < len(tokens) and not tokens[i].isalpha():
                    command = "L"
                    out.append("L")
        elif command == "C":
            out.append("C")
            for _ in range(3):
                out.append(xy_pair())
        elif command == "H":
            out.append("H")
            out.append(fmt(ox + number() * s))
        elif command == "V":
            out.append("V")
            out.append(fmt(oy + number() * s))
        else:
            raise SystemExit(f"unsupported path command {command}")
        if i < len(tokens) and tokens[i].isalpha():
            continue
    return " ".join(out)


def transform_ellipse(cx: float, cy: float, rx: float, ry: float, s: float, ox: float, oy: float) -> str:
    x = ox + cx * s
    y = oy + cy * s
    rxs = rx * s
    rys = ry * s
    return (
        f"M {fmt(x - rxs)} {fmt(y)} "
        f"A {fmt(rxs)} {fmt(rys)} 0 1 1 {fmt(x + rxs)} {fmt(y)} "
        f"A {fmt(rxs)} {fmt(rys)} 0 1 1 {fmt(x - rxs)} {fmt(y)} Z"
    )


def transformed(shapes: list[dict], s: float, ox: float, oy: float) -> list[dict]:
    result = []
    for shape in shapes:
        item = dict(shape)
        if shape["kind"] == "path":
            item["d"] = transform_path(shape["d"], s, ox, oy)
        else:
            item["d"] = transform_ellipse(
                shape["cx"], shape["cy"], shape["rx"], shape["ry"], s, ox, oy
            )
        result.append(item)
    return result


def svg_paths(shapes: list[dict], fills: dict[str, str], opacity: dict[str, float] | None = None) -> str:
    opacity = opacity or {}
    lines = []
    for shape in shapes:
        role = shape["role"]
        fill = fills.get(role)
        if not fill:
            continue
        alpha = opacity.get(role)
        alpha_attr = f' opacity="{alpha}"' if alpha is not None else ""
        lines.append(f'    <path fill="{fill}"{alpha_attr} d="{shape["d"]}" />')
    return "\n".join(lines)


def mark_svg(shapes: list[dict], *, paper: bool, ring: bool, scale: float, ox: float, oy: float, title: str) -> str:
    body = svg_paths(
        transformed(shapes, scale, ox, oy),
        {
            "body": BOWL,
            "rim": BOWL,
            "inner": BOWL_INNER,
            "foot": BOWL,
            "drop": DROP,
            "highlight": DROP_LIGHT,
        },
        {"highlight": 0.55},
    )
    background = f'    <rect width="512" height="512" fill="{PAPER}" />\n' if paper else ""
    ring_line = (
        f'    <circle cx="256" cy="256" r="200.5" fill="none" '
        f'stroke="{RING}" stroke-width="0.68" opacity="0.22" />\n'
        if ring
        else ""
    )
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<!-- {title} 由 docs/logo/tools/export_logo.py 从 bowl-drop.svg 生成，请勿手改。 -->
<svg xmlns="http://www.w3.org/2000/svg"
    width="512"
    height="512"
    viewBox="0 0 512 512">
{background}{ring_line}{body}
</svg>
"""


def android_vector(shapes: list[dict], *, viewport: int, mark_size: float, colors: dict[str, str], alpha: dict[str, float] | None = None) -> str:
    center = viewport / 2
    s = mark_size / MARK_W
    ox = center - MARK_CX * s
    oy = center - MARK_CY * s
    items = transformed(shapes, s, ox, oy)
    alpha = alpha or {}
    lines = []
    for shape in items:
        role = shape["role"]
        fill = colors.get(role)
        if not fill:
            continue
        alpha_attr = ""
        if role in alpha:
            alpha_attr = f'\n        android:fillAlpha="{alpha[role]}"'
        lines.append(
            f'    <path\n'
            f'        android:fillColor="{fill}"{alpha_attr}\n'
            f'        android:pathData="{shape["d"]}" />'
        )
    return "\n".join(lines)


def write_android_vectors(shapes: list[dict], mark_size: float) -> None:
    foreground_colors = {
        "body": PAPER,
        "rim": PAPER,
        "inner": BOWL_INNER,
        "foot": PAPER,
        "drop": DROP_LIGHT,
        "highlight": "#FFFFFF",
    }
    foreground = android_vector(
        shapes,
        viewport=108,
        mark_size=mark_size,
        colors=foreground_colors,
        alpha={"highlight": 0.5},
    )
    FG_XML.write_text(
        f"""<?xml version="1.0" encoding="utf-8"?>
<!-- F6：自适应图标前景（108dp 画布；图形外接矩形 <=52 x 52dp，居中）。
     底色由 @color/ic_launcher_background 提供（#00677D）。
     启动页复用该 drawable；图形约为所在圆直径的 69.4%（<=70%）。 -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
{foreground}
</vector>
""",
        encoding="utf-8",
    )

    mono_colors = {
        "body": "#FFFFFF",
        "rim": "#FFFFFF",
        "foot": "#FFFFFF",
        "drop": "#FFFFFF",
    }
    mono = android_vector(shapes, viewport=108, mark_size=mark_size, colors=mono_colors)
    MONO_XML.write_text(
        f"""<?xml version="1.0" encoding="utf-8"?>
<!-- F6：Android 13+ themed icon 单色层。实心碗 + 水珠，系统按壁纸着色。
     图形外接矩形 <=52 x 52dp，居中。 -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
{mono}
</vector>
""",
        encoding="utf-8",
    )

    small = android_vector(
        shapes,
        viewport=24,
        mark_size=20,
        colors=mono_colors,
    )
    TILE_XML.write_text(
        f"""<?xml version="1.0" encoding="utf-8"?>
<!-- F6：24dp 磁贴 / 小部件标题图标（碗+水珠，纯白由系统着色）。 -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
{small}
</vector>
""",
        encoding="utf-8",
    )


def find_edge() -> str:
    for path in (
        r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
    ):
        if Path(path).exists():
            return path
    raise SystemExit("Edge not found; pass --edge")


def render_svg(svg_path: Path, png_path: Path, edge: str) -> None:
    source = svg_path.read_text(encoding="utf-8")
    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        html = tmp_path / "page.html"
        png = tmp_path / "page.png"
        html.write_text(
            "<!doctype html><meta charset=\"utf-8\">"
            "<style>*{margin:0;padding:0}html,body{width:512px;height:512px;"
            "overflow:hidden;background:#F4EFE3}</style>"
            + source,
            encoding="utf-8",
        )
        command = [
            edge,
            "--headless=new",
            "--disable-gpu",
            "--hide-scrollbars",
            "--no-first-run",
            "--disable-extensions",
            "--force-device-scale-factor=1",
            "--window-size=512,512",
            "--virtual-time-budget=1200",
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
        png_path.parent.mkdir(parents=True, exist_ok=True)
        image.save(png_path, optimize=True)
        print(f"wrote {png_path} ({image.width}x{image.height})")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--edge", default=None)
    args = parser.parse_args()
    edge = args.edge or find_edge()

    shapes = parse_shapes()

    # 512 in-app mark: paper + mark filling 90%.
    mark_scale = 460.0 / MARK_W
    mark_ox = 256.0 - MARK_CX * mark_scale
    mark_oy = 256.0 - MARK_CY * mark_scale
    LOGO_MARK_SVG.write_text(
        mark_svg(
            shapes,
            paper=True,
            ring=False,
            scale=mark_scale,
            ox=mark_ox,
            oy=mark_oy,
            title="Logo 方形标识（关于页/应用内）",
        ),
        encoding="utf-8",
    )

    # 512 README poster: reproduce the 1200 composition at 512.
    poster_scale = 512.0 / 1200.0
    poster_oy = -107.5 * poster_scale
    LOGO_512_SVG.write_text(
        mark_svg(
            shapes,
            paper=True,
            ring=True,
            scale=poster_scale,
            ox=0.0,
            oy=poster_oy,
            title="Logo 512 展示图（README）",
        ),
        encoding="utf-8",
    )

    render_svg(LOGO_MARK_SVG, LOGO_MARK_PNG, edge)
    render_svg(LOGO_512_SVG, LOGO_512_PNG, edge)

    FLUTTER_ASSET.parent.mkdir(parents=True, exist_ok=True)
    FLUTTER_ASSET.write_bytes(LOGO_MARK_PNG.read_bytes())

    write_android_vectors(shapes, icon_mark_size())
    print("wrote Android vectors")


if __name__ == "__main__":
    main()
