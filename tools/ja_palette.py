#!/usr/bin/env python3
"""把 sheet 出的角色图量化到项目色板，去掉抗锯齿和半透明边缘。

生成图是「缩小的照片」：2000+ 种颜色、71% 的像素只出现一两次。
星露谷那种质感是硬边纯色块，所以这里做两件事：
  1. 二值化 alpha：只保留全不透明像素，边缘不留半透明
  2. 每个像素贴到最近的色板色（RGB 欧氏距离），颜色数压到色板大小

用法：
    python3 tools/ja_palette.py
    python3 tools/ja_palette.py --dir docs/design/ja-sheet --sizes 96,64
"""

import argparse
import json
import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
DIRS = ["down", "left", "right", "up"]


def project_palette() -> list[tuple[int, int, int]]:
    """从 scripts/level.gd 和 street.gd 抽色板，和场景保持一致。"""
    colors = []
    for f in ("scripts/level.gd", "scripts/world/street.gd"):
        text = (ROOT / f).read_text()
        for hex6 in re.findall(r'Color\("#([0-9a-fA-F]{6})"\)', text):
            rgb = tuple(int(hex6[i : i + 2], 16) for i in (0, 2, 4))
            if rgb not in colors:
                colors.append(rgb)
    # 补几个皮肤和校服色，避免把脸压成灰
    extras = [
        (240, 200, 168), (214, 168, 128), (172, 124, 92),
        (52, 40, 34), (30, 24, 20),
        (58, 96, 160), (32, 60, 110), (222, 226, 232),
        (170, 58, 48), (120, 40, 36),
    ]
    for rgb in extras:
        if rgb not in colors:
            colors.append(rgb)
    return colors


def quantize(im: Image.Image, palette: list[tuple[int, int, int]]) -> Image.Image:
    im = im.convert("RGBA")
    px = im.load()
    cache = {}
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 128:
                px[x, y] = (0, 0, 0, 0)
                continue
            key = (r, g, b)
            hit = cache.get(key)
            if hit is None:
                hit = min(palette, key=lambda p: (p[0] - r) ** 2 + (p[1] - g) ** 2 + (p[2] - b) ** 2)
                cache[key] = hit
            px[x, y] = (hit[0], hit[1], hit[2], 255)
    return im


def stats(path: Path) -> dict:
    im = Image.open(path).convert("RGBA")
    px = [p for p in im.getdata() if p[3] > 0]
    colors = len(set(px))
    semi = sum(1 for p in im.getdata() if 0 < p[3] < 255)
    return {"colors": colors, "semi_alpha": semi, "opaque": len(px)}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", default=str(ROOT / "docs/design/ja-sheet"))
    ap.add_argument("--sizes", default="96,64,48")
    ap.add_argument("--suffix", default="_pal")
    args = ap.parse_args()

    out = Path(args.dir)
    palette = project_palette()
    print(f"色板 {len(palette)} 色", flush=True)

    report = {"palette": ["#%02x%02x%02x" % c for c in palette], "files": {}}
    for size in (int(s) for s in args.sizes.split(",")):
        for name in DIRS:
            src = out / f"player_{name}_{size}.png"
            if not src.exists():
                continue
            dst = out / f"player_{name}_{size}{args.suffix}.png"
            quantize(Image.open(src), palette).save(dst)
            s = stats(dst)
            report["files"][dst.name] = s
            print(f"{dst.name:32s} 颜色 {s['colors']:3d}  半透明 {s['semi_alpha']}", flush=True)

        loop_src = out / f"player_walk_loop_{size}.png"
        if loop_src.exists():
            dst = out / f"player_walk_loop_{size}{args.suffix}.png"
            quantize(Image.open(loop_src), palette).save(dst)

    (out / "palette_report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
