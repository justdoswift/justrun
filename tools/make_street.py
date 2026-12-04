#!/usr/bin/env python3
"""生成街区四屏的瓦片和道具贴图。

用法：python3 tools/make_street.py
输出：assets/tiles/{asphalt,brick,arcade_floor,net_floor}_0..2.png
      assets/props/{planter,street_trash,street_bike,low_wall,
                    arcade_cabinet,claw_machine,net_station,
                    net_counter,net_sofa,clutter,meter_box}.png
"""

import random
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
TILE_OUT = ROOT / "assets" / "tiles"
PROP_OUT = ROOT / "assets" / "props"

ASPHALT = "#43474d"
ASPHALT_DARK = "#35383e"
ASPHALT_LIGHT = "#4f535a"
BRICK = "#66504b"
BRICK_LIGHT = "#77605a"
BRICK_DARK = "#4d3c39"
ARCADE_FLOOR = "#3a333a"
ARCADE_FLOOR_DARK = "#2b252b"
NET_FLOOR = "#383b41"
NET_FLOOR_DARK = "#2a2d32"
WOOD = "#6b4a34"
WOOD_L = "#8a6547"
WOOD_D = "#42301f"
TILE = "#8d9490"
TILE_L = "#a5aaa4"
TILE_D = "#6a716d"
IRON = "#5a615f"
IRON_L = "#7c8481"
IRON_D = "#3a403f"
STONE = "#7a7b74"
RED = "#a33b34"
RED_D = "#7a2622"
BRASS = "#c9a35c"
WARM = "#f0d9a8"
WHITE = "#e8e4d8"
GRAY = "#9aa09a"
SHADOW = "#1e232c"


def C(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


class Sprite:
    def __init__(self, w, h):
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.w, self.h = w, h

    def px(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.im.putpixel((int(x), int(y)), c if isinstance(c, tuple) else C(c))

    def rect(self, x, y, w, h, c):
        col = c if isinstance(c, tuple) else C(c)
        for yy in range(int(y), int(y + h)):
            for xx in range(int(x), int(x + w)):
                self.px(xx, yy, col)

    def line(self, x0, y0, x1, y1, c):
        col = c if isinstance(c, tuple) else C(c)
        dx, dy = abs(x1 - x0), abs(y1 - y0)
        sx = 1 if x0 < x1 else -1
        sy = 1 if y0 < y1 else -1
        err = dx - dy
        while True:
            self.px(x0, y0, col)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 > -dy:
                err -= dy
                x0 += sx
            if e2 < dx:
                err += dx
                y0 += sy

    def circle(self, cx, cy, r, c):
        col = c if isinstance(c, tuple) else C(c)
        for y in range(int(cy - r), int(cy + r) + 1):
            for x in range(int(cx - r), int(cx + r) + 1):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                    self.px(x, y, col)

    def ring(self, cx, cy, r, c, thickness=1.0):
        col = c if isinstance(c, tuple) else C(c)
        lo = (r - thickness) ** 2
        hi = r * r
        for y in range(int(cy - r), int(cy + r) + 1):
            for x in range(int(cx - r), int(cx + r) + 1):
                d = (x - cx) ** 2 + (y - cy) ** 2
                if lo <= d <= hi:
                    self.px(x, y, col)

    def save(self, name, out):
        self.im.save(out / f"{name}.png")
        return name


# ---------------------------------------------------------------- 瓦片

def asphalt(seed):
    """沥青 32×32：细骨料，只用 1px 低对比颗粒，平铺不显重复。"""
    s = Sprite(32, 32)
    s.rect(0, 0, 32, 32, ASPHALT)
    rnd = random.Random(1200 + seed)
    for _ in range(100):
        x, y = rnd.randrange(32), rnd.randrange(32)
        r = rnd.random()
        if r < 0.55:
            s.px(x, y, (53, 56, 62, 85))
        elif r < 0.85:
            s.px(x, y, (79, 83, 90, 85))
        else:
            s.px(x, y, (67, 71, 77, 120))
    for _ in range(2):
        x, y = rnd.randrange(4, 27), rnd.randrange(4, 27)
        s.rect(x, y, rnd.randint(3, 5), 1, (53, 56, 62, 40))
    return s.save(f"asphalt_{seed}", TILE_OUT)


def shade(h, f):
    h = h.lstrip("#")
    r, g, b = int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)
    return (max(0, min(255, int(r * f))), max(0, min(255, int(g * f))), max(0, min(255, int(b * f))), 255)


def brick(seed):
    """砖墙 64×24：三排错缝砖，砖 31×7，每块砖深浅略有差别。"""
    s = Sprite(64, 24)
    rnd = random.Random(77 + seed)
    s.rect(0, 0, 64, 24, BRICK_DARK)
    for row in range(3):
        y = row * 8
        off = 0 if row % 2 == 0 else -16
        for i in range(4):
            x = off + i * 32
            x0, x1 = max(0, x), min(64, x + 31)
            if x1 <= x0:
                continue
            col = shade(BRICK, rnd.uniform(0.92, 1.07))
            s.rect(x0, y + 1, x1 - x0, 6, col)
            s.rect(x0, y + 1, x1 - x0, 1, BRICK_LIGHT)
            s.rect(x0, y + 6, x1 - x0, 1, C(BRICK_DARK, 170))
    for _ in range(8):
        x, y = rnd.randrange(64), rnd.randrange(24)
        s.px(x, y, C(BRICK_LIGHT if rnd.random() < 0.5 else BRICK_DARK, 110))
    return s.save(f"brick_{seed}", TILE_OUT)


def floor_tile(name, base, grout, seed):
    """室内地砖 24×24：右上两条砖缝，低对比磨损。"""
    s = Sprite(24, 24)
    s.rect(0, 0, 24, 24, base)
    s.rect(0, 0, 24, 1, grout)
    s.rect(0, 0, 1, 24, grout)
    s.rect(0, 23, 24, 1, C(grout, 120))
    rnd = random.Random(900 + seed)
    for _ in range(10):
        x, y = rnd.randrange(2, 23), rnd.randrange(2, 23)
        s.px(x, y, C(grout, 70))
    for _ in range(3):
        x, y = rnd.randrange(3, 20), rnd.randrange(3, 20)
        s.rect(x, y, 3, 1, C(grout, 45))
    return s.save(f"{name}_{seed}", TILE_OUT)


# ---------------------------------------------------------------- 道具

def planter():
    """花盆 24×25：木箱 + 三簇冬青，箱底落在 25。"""
    s = Sprite(24, 25)
    # 木箱
    s.rect(1, 12, 22, 13, WOOD_D)
    s.rect(1, 12, 22, 2, WOOD_L)
    s.rect(2, 14, 20, 11, WOOD)
    for x in (5, 12, 19):
        s.rect(x, 15, 1, 9, C(WOOD_D, 170))
    s.rect(2, 24, 20, 1, C(SHADOW, 120))
    # 土
    s.rect(3, 10, 18, 3, "#2b2521")
    s.rect(4, 10, 16, 1, "#3a3028")
    # 叶簇：深底 + 亮面
    for (cx, cy, r) in [(7, 7, 5), (13, 4, 6), (18, 8, 4)]:
        s.circle(cx, cy, r, "#3f5044")
        s.circle(cx - 1, cy - 1, r - 2, "#4c5a50")
        s.px(cx - 2, cy - 2, "#5d6b5c")
    return s.save("planter", PROP_OUT)


def street_trash():
    """街边垃圾桶 24×27：桶盖、竖棱、底部阴影。"""
    s = Sprite(24, 27)
    s.rect(1, 4, 22, 22, IRON)
    s.rect(1, 4, 22, 1, IRON_L)
    s.rect(22, 5, 1, 21, C(IRON_D, 200))
    for x in range(4, 22, 4):
        s.rect(x, 7, 1, 17, C(IRON_D, 130))
    # 桶盖
    s.rect(0, 0, 24, 4, IRON_D)
    s.rect(0, 0, 24, 1, IRON_L)
    s.rect(8, 1, 8, 1, IRON)
    s.rect(10, 2, 4, 1, C(SHADOW, 200))
    # 里面露出来的垃圾
    s.rect(4, 3, 3, 1, WHITE)
    s.rect(17, 3, 2, 1, C(RED, 180))
    s.rect(1, 26, 22, 1, C(SHADOW, 110))
    return s.save("street_trash", PROP_OUT)


def street_bike():
    """二八自行车 36×24：两个轮圈、三角车架、车座和车把。"""
    s = Sprite(36, 24)
    for cx in (8, 28):
        s.ring(cx, 16, 7, IRON, 2.0)
        s.ring(cx, 16, 6, IRON_L, 1.0)
        for a in range(0, 360, 60):
            import math
            s.line(cx, 16, cx + int(round(math.cos(math.radians(a)) * 5)), 16 + int(round(math.sin(math.radians(a)) * 5)), C(IRON, 170))
    # 车架：先描一道深色再压亮色，暗底上才有重量
    frame = [(8, 16, 18, 5), (18, 5, 28, 16), (8, 16, 21, 18), (21, 18, 28, 16)]
    for (x0, y0, x1, y1) in frame:
        s.line(x0, y0 + 1, x1, y1 + 1, C(SHADOW, 160))
        s.line(x0, y0, x1, y1, IRON_L)
    # 座管与车把
    s.line(18, 5, 15, 1, IRON_L)
    s.rect(12, 0, 6, 2, WOOD_D)
    s.line(28, 16, 27, 2, IRON_L)
    s.rect(24, 1, 7, 1, IRON_L)
    # 脚踏
    s.rect(19, 17, 4, 1, IRON)
    s.rect(1, 22, 34, 2, C(SHADOW, 90))
    return s.save("street_bike", PROP_OUT)


def low_wall():
    """矮墙 80×76：砖身 + 石压顶，砖比远景墙略大。"""
    s = Sprite(80, 76)
    rnd = random.Random(303)
    s.rect(0, 5, 80, 71, BRICK_DARK)
    for row in range(8):
        y = 6 + row * 9
        off = 0 if row % 2 == 0 else -20
        for i in range(3):
            x = off + i * 40
            x0, x1 = max(0, x), min(80, x + 39)
            if x1 <= x0:
                continue
            col = shade(BRICK, rnd.uniform(0.92, 1.07))
            s.rect(x0, y, x1 - x0, 8, col)
            s.rect(x0, y, x1 - x0, 1, BRICK_LIGHT)
    # 压顶
    s.rect(0, 0, 80, 5, STONE)
    s.rect(0, 0, 80, 1, TILE_L)
    s.rect(0, 4, 80, 1, C(SHADOW, 200))
    s.rect(0, 74, 80, 2, C(SHADOW, 140))
    return s.save("low_wall", PROP_OUT)


def arcade_cabinet():
    """街机柜 40×84：红灯箱、屏幕、摇杆按钮、投币门。"""
    s = Sprite(40, 84)
    s.rect(0, 0, 40, 84, IRON_D)
    s.rect(0, 0, 1, 84, IRON)
    s.rect(39, 0, 1, 84, C(SHADOW, 200))
    # 灯箱
    s.rect(2, 2, 36, 9, RED_D)
    s.rect(2, 2, 36, 1, "#b8503f")
    s.rect(4, 4, 32, 5, "#2a1a1c")
    s.rect(6, 5, 28, 1, C(WARM, 200))
    s.rect(8, 7, 24, 1, C(WARM, 110))
    # 屏幕
    s.rect(4, 13, 32, 36, "#20262c")
    s.rect(5, 14, 30, 34, "#0b0f13")
    s.rect(6, 15, 28, 30, "#0f1a22")
    s.rect(8, 30, 24, 1, "#3d4a3a")
    s.rect(10, 26, 4, 3, WOOD_L)
    s.rect(18, 22, 6, 4, RED)
    s.rect(26, 28, 3, 3, BRASS)
    s.rect(7, 16, 10, 1, "#2b3a3f")
    # 控制台
    s.rect(2, 50, 36, 11, "#241f24")
    s.rect(2, 50, 36, 1, IRON)
    s.circle(10, 55, 3, RED)
    s.circle(10, 55, 1, "#d05a48")
    s.circle(19, 55, 2, BRASS)
    s.circle(26, 55, 2, TILE)
    s.circle(33, 55, 2, "#4a5563")
    # 投币门
    s.rect(14, 64, 12, 16, "#15181f")
    s.rect(16, 66, 8, 3, BRASS)
    s.rect(17, 72, 6, 1, IRON)
    s.rect(2, 80, 36, 3, C(SHADOW, 170))
    return s.save("arcade_cabinet", PROP_OUT)


def claw_machine():
    """娃娃机 64×76：玻璃柜、毛绒、爪子、出货口。"""
    s = Sprite(64, 76)
    s.rect(0, 0, 64, 76, IRON_D)
    s.rect(0, 0, 64, 3, RED_D)
    s.rect(0, 0, 64, 1, "#b8503f")
    # 玻璃柜
    s.rect(5, 6, 54, 40, "#141a20")
    s.rect(5, 6, 54, 1, C("#5d7f8a", 220))
    s.rect(5, 6, 1, 40, C("#5d7f8a", 160))
    plush = [RED, BRASS, TILE, "#4c5a50", "#a87050", "#c05a6a"]
    for i in range(6):
        s.circle(14 + (i % 3) * 16, 34 + (i // 3) * 8, 4, plush[i])
    # 爪子
    s.line(32, 8, 32, 22, IRON_L)
    s.rect(29, 22, 6, 4, IRON_L)
    s.line(29, 26, 26, 30, IRON_L)
    s.line(35, 26, 38, 30, IRON_L)
    # 出货口
    s.rect(10, 54, 44, 14, "#0f1317")
    s.rect(12, 56, 40, 2, C(IRON, 160))
    # 投币
    s.rect(50, 50, 8, 6, BRASS)
    s.rect(52, 52, 4, 1, C(SHADOW, 220))
    s.rect(0, 72, 64, 4, C(SHADOW, 150))
    return s.save("claw_machine", PROP_OUT)


def net_station():
    """网吧机位 64×88：椅子、桌子、CRT、键盘。脚底在 88。"""
    s = Sprite(64, 88)
    # 椅子：靠背 + 坐垫 + 两条腿，别糊成柜子
    s.rect(22, 58, 20, 10, "#38445c")
    s.rect(22, 58, 20, 1, "#4d576e")
    s.rect(20, 68, 24, 5, "#2b3242")
    s.rect(20, 68, 24, 1, "#38445c")
    s.rect(22, 73, 3, 11, IRON_D)
    s.rect(39, 73, 3, 11, IRON_D)
    s.rect(20, 83, 24, 1, C(SHADOW, 150))
    # 桌子
    s.rect(0, 52, 64, 8, "#3a4257")
    s.rect(0, 52, 64, 1, "#4d576e")
    s.rect(4, 60, 4, 24, IRON_D)
    s.rect(56, 60, 4, 24, IRON_D)
    # CRT
    s.rect(10, 0, 44, 40, "#2b3242")
    s.rect(10, 0, 44, 1, "#4d576e")
    s.rect(12, 2, 40, 32, "#0b1119")
    s.rect(14, 4, 36, 28, "#0f1a22")
    s.rect(16, 8, 18, 2, "#6a8a8e")
    s.rect(16, 13, 26, 2, "#4f6a70")
    s.rect(16, 18, 22, 2, "#4f6a70")
    s.rect(16, 23, 14, 2, "#6a8a8e")
    s.rect(26, 40, 12, 4, "#242b38")
    # 键盘
    s.rect(14, 44, 36, 8, "#4a5563")
    for i in range(5):
        s.rect(16 + i * 7, 46, 5, 2, "#6b7a91")
    return s.save("net_station", PROP_OUT)


def net_counter():
    """网吧吧台 96×62：木台面 + 泡面/烟/纸杯 + 前板。"""
    s = Sprite(96, 62)
    # 台面
    s.rect(0, 8, 96, 18, "#3d332b")
    s.rect(0, 8, 96, 3, WOOD_L)
    # 前板
    s.rect(0, 26, 96, 36, "#332c26")
    s.rect(0, 26, 96, 1, "#3d332b")
    for x in range(8, 96, 12):
        s.rect(x, 28, 1, 32, C("#2b2521", 130))
    # 泡面
    s.rect(12, 0, 18, 8, "#d8d2bd")
    s.rect(14, 2, 14, 4, "#a87050")
    # 烟
    s.rect(40, 2, 12, 6, RED)
    s.rect(40, 2, 12, 1, "#b8503f")
    # 纸杯
    s.rect(64, 1, 10, 7, WHITE)
    s.rect(66, 4, 6, 2, RED)
    s.rect(0, 60, 96, 2, C(SHADOW, 150))
    return s.save("net_counter", PROP_OUT)


def net_sofa():
    """网吧沙发 72×22：靠背、两只扶手、两块坐垫。"""
    s = Sprite(72, 22)
    s.rect(0, 0, 72, 8, "#4c4842")
    s.rect(0, 0, 72, 1, "#5d5951")
    # 扶手
    s.rect(0, 4, 8, 14, "#4a4640")
    s.rect(64, 4, 8, 14, "#4a4640")
    s.rect(0, 4, 8, 1, "#5d5951")
    s.rect(64, 4, 8, 1, "#5d5951")
    # 坐垫
    for i in range(2):
        x = 8 + i * 28
        s.rect(x, 8, 26, 10, "#45413c")
        s.rect(x, 8, 26, 1, "#54504a")
        s.rect(x, 17, 26, 1, "#2a2724")
    s.rect(0, 20, 72, 2, C(SHADOW, 160))
    return s.save("net_sofa", PROP_OUT)


def clutter():
    """楼道杂物 58×38：木箱、纸箱、红塑料桶。"""
    s = Sprite(58, 38)
    # 大木箱
    s.rect(0, 6, 58, 28, WOOD_D)
    s.rect(0, 6, 58, 1, WOOD_L)
    s.rect(2, 8, 54, 24, WOOD)
    for x in range(8, 54, 12):
        s.rect(x, 10, 1, 20, C(WOOD_D, 140))
    # 箱盖上的红桶
    s.rect(8, 0, 18, 8, RED_D)
    s.rect(8, 0, 18, 1, "#b8503f")
    s.rect(11, -2, 12, 2, RED_D)
    # 纸箱
    s.rect(34, 2, 20, 6, "#b8a98e")
    s.rect(34, 2, 20, 1, "#d8c9ae")
    s.rect(43, 2, 1, 6, "#8a7a62")
    s.rect(0, 34, 58, 4, C(SHADOW, 110))
    return s.save("clutter", PROP_OUT)


def meter_box():
    """电表箱 24×28：铁箱、电表窗、黄铜锁。"""
    s = Sprite(24, 28)
    s.rect(0, 0, 24, 28, IRON)
    s.rect(0, 0, 24, 1, IRON_L)
    s.rect(23, 1, 1, 27, C(IRON_D, 200))
    s.rect(3, 4, 18, 10, "#2a2d32")
    s.rect(4, 5, 16, 8, "#3d444a")
    s.rect(6, 7, 12, 1, C(TILE, 120))
    s.rect(12, 16, 2, 6, BRASS)
    s.rect(11, 22, 4, 2, BRASS)
    s.rect(0, 26, 24, 2, C(SHADOW, 120))
    return s.save("meter_box", PROP_OUT)


def main():
    TILE_OUT.mkdir(parents=True, exist_ok=True)
    PROP_OUT.mkdir(parents=True, exist_ok=True)
    for i in range(3):
        asphalt(i)
        brick(i)
        floor_tile("arcade_floor", ARCADE_FLOOR, ARCADE_FLOOR_DARK, i)
        floor_tile("net_floor", NET_FLOOR, NET_FLOOR_DARK, i)
    for fn in (planter, street_trash, street_bike, low_wall, arcade_cabinet,
               claw_machine, net_station, net_counter, net_sofa, clutter, meter_box):
        name = fn()
        print(f"{name:16s} {fn.__doc__.splitlines()[0] if fn.__doc__ else ''}")


if __name__ == "__main__":
    main()
