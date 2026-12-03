#!/usr/bin/env python3
"""生成无缝瓦片。

规则来自手绘样板 docs/design/sample/tile_*.png，不是随机撒点：

1. 一个光源，左上。硬表面（地砖、瓷砖）只在格的「上边 + 左边」画 1px 缝，
   相邻格拼起来正好一条线；软表面（白墙）左上 1px 受光、右下 1px 背光。
2. 每块最多 4–5 色，85% 以上是基色。留白就是基色，格内不再加高光。
3. 细节是 1–5px 的短笔画，位置按变体写死；不用 random，不做颗粒噪点。
4. 三个变体分工：0 干净（多数）、1 中等、2 带一处划痕/污渍（少数）。
   level.gd 按 7:2:1 挑变体，所以整片地面大部分是干净的。
5. 地砖、白墙、墙裙用 32px 一块，缝少一半；厕所小瓷砖保持 16px。

输出：assets/tiles/*.png（最近邻，不缩放）

用法：python3 tools/make_tiles.py
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "tiles"


def C(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def mix(a, b, t):
    """按比例混合两色，t=0 得 a，t=1 得 b。"""
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


WHITE = (255, 248, 236)
INK = (26, 24, 22)

# ---------------- 材质基色（和 scripts/level.gd 一致） ----------------
FLOOR = C("#9a8f7c")
TILE = C("#c2c8bc")
WALL = C("#d9ceb4")
WAINSCOT = C("#4b6b4a")


class Surface:
    """一块材质的四档色：基色、亮、暗、缝。"""

    def __init__(self, base, light=0.28, shade=0.16, joint=0.20):
        self.base = base
        self.light = mix(base, WHITE, light)
        self.shade = mix(base, INK, shade)
        self.joint = mix(base, INK, joint)


class Tile:
    def __init__(self, base, size):
        self.s = size
        self.im = Image.new("RGBA", (size, size), base)

    def px(self, x, y, c):
        if 0 <= x < self.s and 0 <= y < self.s:
            self.im.putpixel((x, y), c)

    def rect(self, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.px(xx, yy, c)

    def save(self, path):
        self.im.save(path)


def jointed(mat, size):
    """硬表面：上边和左边各 1px 缝，平铺后接成一条线。"""
    t = Tile(mat.base, size)
    t.rect(0, 0, size, 1, mat.joint)
    t.rect(0, 0, 1, size, mat.joint)
    return t


def plastered(mat, size):
    """软表面：左上 1px 受光，右下 1px 背光。"""
    t = Tile(mat.base, size)
    t.rect(0, 0, size, 1, mat.light)
    t.rect(0, 0, 1, size, mat.light)
    t.rect(0, size - 1, size, 1, mat.shade)
    t.rect(size - 1, 0, 1, size, mat.shade)
    return t


# ---------------- 地面：32px 水磨石大板 ----------------
FLOOR_MAT = Surface(FLOOR, light=0.18, shade=0.14, joint=0.17)
FLOOR_CHIP_D = mix(FLOOR, INK, 0.22)
FLOOR_CHIP_L = mix(FLOOR, WHITE, 0.17)


def floor_tile(variant):
    t = jointed(FLOOR_MAT, 32)
    if variant == 0:
        # 干净：一颗石子，一段 4px 磨痕
        t.px(7, 6, FLOOR_CHIP_D)
        t.rect(18, 12, 4, 1, FLOOR_CHIP_L)
        t.px(24, 24, FLOOR_CHIP_D)
    elif variant == 1:
        # 中等：一段 5px 亮痕 + 两颗石子
        t.rect(6, 9, 5, 1, FLOOR_CHIP_L)
        t.px(21, 7, FLOOR_CHIP_D)
        t.px(14, 22, FLOOR_CHIP_D)
    else:
        # 少数：一道 8px 斜划痕 + 一颗石子
        for i in range(8):
            t.px(7 + i, 24 - i, FLOOR_MAT.shade)
        t.px(23, 9, FLOOR_CHIP_D)
    return t


# ---------------- 厕所：16px 小瓷砖 ----------------
TILE_MAT = Surface(TILE, light=0.24, shade=0.14, joint=0.22)


def tile_floor(variant):
    t = jointed(TILE_MAT, 16)
    # 釉面只在左上角反一小段光
    t.rect(1, 1, 3, 1, TILE_MAT.light)
    t.rect(1, 1, 1, 3, TILE_MAT.light)
    if variant == 0:
        t.px(9, 9, TILE_MAT.shade)
    elif variant == 1:
        t.rect(8, 6, 2, 1, TILE_MAT.shade)
        t.px(4, 11, TILE_MAT.shade)
    else:
        t.rect(10, 10, 2, 2, TILE_MAT.shade)
        t.px(5, 6, TILE_MAT.light)
    return t


# ---------------- 上半墙：32px 旧白墙 ----------------
WALL_MAT = Surface(WALL, light=0.16, shade=0.10, joint=0.14)
WALL_STROKE = mix(WALL, INK, 0.06)


def wall_tile(variant):
    t = plastered(WALL_MAT, 32)
    if variant == 0:
        t.rect(6, 11, 7, 1, WALL_STROKE)
        t.rect(21, 22, 4, 1, WALL_STROKE)
    elif variant == 1:
        t.rect(5, 19, 6, 1, WALL_STROKE)
        t.rect(24, 8, 3, 1, WALL_STROKE)
        t.rect(12, 10, 1, 3, WALL_STROKE)
    else:
        # 少数：一条带拐弯的细裂纹
        x = 17
        for y in range(6, 22):
            t.px(x, y, WALL_STROKE)
            if y == 12:
                x += 1
            elif y == 17:
                x -= 1
        t.rect(7, 25, 4, 1, WALL_STROKE)
    return t


# ---------------- 墙裙：32px 四块竖木板 ----------------
WAINSCOT_MAT = Surface(WAINSCOT, light=0.20, shade=0.18, joint=0.24)
WAINSCOT_GRAIN = mix(WAINSCOT, WHITE, 0.10)


def wainscot_tile(variant):
    t = Tile(WAINSCOT_MAT.base, 32)
    for x0 in (0, 8, 16, 24):
        t.rect(x0, 0, 1, 32, WAINSCOT_MAT.joint)
        t.rect(x0 + 1, 0, 1, 32, mix(WAINSCOT, WHITE, 0.08))
    t.rect(0, 0, 32, 1, WAINSCOT_MAT.light)
    t.rect(0, 31, 32, 1, WAINSCOT_MAT.shade)
    if variant == 0:
        t.rect(4, 9, 3, 1, WAINSCOT_GRAIN)
        t.rect(20, 20, 3, 1, WAINSCOT_GRAIN)
    elif variant == 1:
        t.rect(11, 15, 4, 1, WAINSCOT_GRAIN)
        t.px(26, 7, WAINSCOT_MAT.shade)
    else:
        t.rect(3, 12, 5, 1, WAINSCOT_MAT.shade)
        t.rect(19, 24, 4, 1, WAINSCOT_GRAIN)
    return t


SPECS = {
    "floor": (floor_tile, 32),
    "tile": (tile_floor, 16),
    "wall": (wall_tile, 32),
    "wainscot": (wainscot_tile, 32),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (fn, size) in SPECS.items():
        for i in range(3):
            path = OUT / f"{name}_{i}.png"
            fn(i).save(path)
            print("tile", path.name, (size, size))
    preview()


def preview():
    """每个材质平铺 3×3 看接缝；变体 0 与变体 2 各一片。"""
    names = list(SPECS.keys())
    pad = 10
    col_w = [SPECS[n][1] * 3 for n in names]
    width = sum(col_w) + pad * (len(names) + 1)
    row_h = max(col_w) * 2 + pad * 3
    page = Image.new("RGB", (width, row_h), (26, 22, 20))
    x0 = pad
    for i, name in enumerate(names):
        fn, size = SPECS[name]
        for row, variant in enumerate((0, 2)):
            for y in range(3):
                for x in range(3):
                    v = variant if (x + y) % 4 == 0 else 0
                    page.paste(fn(v).im.convert("RGB"),
                               (x0 + x * size, pad + row * (col_w[i] + pad) + y * size))
        x0 += col_w[i] + pad
    out = ROOT / "docs" / "design" / "tiles_contact.png"
    page.resize((page.width * 4, page.height * 4), Image.Resampling.NEAREST).save(out)
    print("preview", out)


if __name__ == "__main__":
    main()
