#!/usr/bin/env python3
"""把 svntax 的 4×4 sheet 切成 Godot 能用的条带。

- 去背：从四边泛洪，只去掉和边缘连通的近白像素，衣服上的白色保留
- 缩放：面积平均（BOX），不用最近邻；最近邻会把描边和眼睛削碎
- 输出：96（原始）、64、48 三档，每档 3 帧原条 + 4 帧循环条（0,1,2,1）

用法：
    python3 tools/ja_sheet_cut.py
    python3 tools/ja_sheet_cut.py --sheet docs/design/ja-sheet/player_sheet_512.png --out docs/design/ja-sheet
"""

import argparse
import json
from collections import deque
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
DIRS = ["down", "left", "right", "up"]
SIZES = [96, 64, 48]
# 3 帧走路按 0→1→2→1 播，两脚各迈一次，首尾接得上
LOOP = [0, 1, 2, 1]
WHITE = 238


def _is_white(px, x, y) -> bool:
    r, g, b, _ = px[x, y]
    return r > WHITE and g > WHITE and b > WHITE


def flood_background(tile: Image.Image) -> Image.Image:
    """只去掉和边缘连通的白色，避免把校服白条也抠掉。"""
    w, h = tile.size
    px = tile.load()
    seen = bytearray(w * h)
    queue = deque()

    for x in range(w):
        for y in (0, h - 1):
            if _is_white(px, x, y):
                queue.append((x, y))
                seen[y * w + x] = 1
    for y in range(h):
        for x in (0, w - 1):
            if _is_white(px, x, y):
                queue.append((x, y))
                seen[y * w + x] = 1

    while queue:
        x, y = queue.popleft()
        px[x, y] = (0, 0, 0, 0)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and _is_white(px, nx, ny):
                seen[ny * w + nx] = 1
                queue.append((nx, ny))
    return tile


def cut_tiles(sheet: Image.Image) -> dict:
    """4×4 切格，只取前 3 列走路帧。返回 {dir: [frame, ...]}。"""
    im = sheet.convert("RGBA")
    cell = im.width // 4
    out: dict[str, list[Image.Image]] = {}
    for row, name in enumerate(DIRS):
        frames = []
        for col in range(3):
            tile = im.crop((col * cell, row * cell, (col + 1) * cell, (row + 1) * cell))
            tile = flood_background(tile)
            bbox = tile.getbbox()
            if bbox:
                tile = tile.crop(bbox)
            frames.append(tile)
        out[name] = frames
    return out


def fit(frames: list[Image.Image], size: int) -> list[Image.Image]:
    """同方向统一缩放（面积平均），脚底中心对齐到画布底部中央。"""
    tallest = max(f.height for f in frames)
    widest = max(f.width for f in frames)
    scale = min(size / max(tallest, 1), size / max(widest, 1))
    out = []
    for f in frames:
        w = max(1, round(f.width * scale))
        h = max(1, round(f.height * scale))
        resized = f.resize((w, h), Image.Resampling.BOX if scale < 1 else Image.Resampling.NEAREST)
        canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        canvas.paste(resized, ((size - w) // 2, size - h))
        out.append(canvas)
    return out


def horizontal(frames: list[Image.Image]) -> Image.Image:
    size = frames[0].height
    out = Image.new("RGBA", (size * len(frames), size), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.paste(f, (i * size, 0))
    return out


def contact(sets: dict, size: int, out: Path) -> None:
    font_path = ROOT / "assets/fonts/ark12.ttf"
    label = ImageFont.truetype(str(font_path), 16)
    title = ImageFont.truetype(str(font_path), 22)
    scale = max(1, 288 // size)
    cell = size * scale
    gap = 14
    W = gap * 2 + 3 * (cell + gap)
    H = 70 + 4 * (cell + 26)
    img = Image.new("RGB", (W, H), "#15181f")
    d = ImageDraw.Draw(img)
    d.text((gap, 12), f"主角 · {size}px · 3 帧走路（面积平均缩放）", font=title, fill="#f0d9a8")
    for row, name in enumerate(DIRS):
        y = 56 + row * (cell + 26)
        d.text((gap, y), name, font=label, fill="#9aa09a")
        for i, f in enumerate(sets[name]):
            big = f.resize((cell, cell), Image.Resampling.NEAREST)
            img.paste(big, (gap + i * (cell + gap), y + 18), big)
    img.save(out)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--sheet", default=str(ROOT / "docs/design/ja-sheet/player_sheet_512.png"))
    ap.add_argument("--out", default=str(ROOT / "docs/design/ja-sheet"))
    args = ap.parse_args()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)

    tiles = cut_tiles(Image.open(args.sheet))
    manifest = {"source": args.sheet, "sizes": SIZES, "loop": LOOP, "files": {}}

    for size in SIZES:
        sets = {name: fit(tiles[name], size) for name in DIRS}
        for name in DIRS:
            p = out / f"player_{name}_{size}.png"
            horizontal(sets[name]).save(p)
            manifest["files"][f"{name}_{size}"] = str(p)
        looped = {name: [sets[name][i] for i in LOOP] for name in DIRS}
        p = out / f"player_walk_loop_{size}.png"
        grid = Image.new("RGBA", (size * len(LOOP), size * len(DIRS)), (0, 0, 0, 0))
        for row, name in enumerate(DIRS):
            grid.paste(horizontal(looped[name]), (0, row * size))
        grid.save(p)
        manifest["files"][f"walk_loop_{size}"] = str(p)
        contact(sets, size, out / f"contact_{size}.png")
        print(f"{size}px ok", flush=True)

    (out / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
