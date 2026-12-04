#!/usr/bin/env python3
"""生成所有场景道具的像素贴图，替代 level.gd 里 draw_rect 画的形状。

每个道具是一个独立 PNG，尺寸按游戏内像素；level.gd 只负责 draw_texture。
中文文字（班牌、校牌、厕所牌）仍用字体渲染，因为像素字体比画字清楚。

用法：python3 tools/make_props.py
输出：assets/props/*.png
"""

import random
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "props"

# ---- 色板（与 level.gd 一致）----
INK = "#15181f"
SHADOW = "#1e232c"
WALL = "#d9ceb4"
WALL_L = "#ece2c9"
WALL_D = "#b8ac92"
FLOOR = "#9a8f7c"
FLOOR_D = "#786e5d"
FLOOR_L = "#ada291"
TILE = "#c2c8bc"
TILE_L = "#d6dbcf"
TILE_D = "#9aa296"
WOOD = "#6b4a34"
WOOD_L = "#8a6547"
WOOD_D = "#42301f"
IRON = "#5a615f"
IRON_L = "#7c8481"
IRON_D = "#3a403f"
STONE = "#8d8371"
RED = "#a33b34"
RED_D = "#7a2622"
BRASS = "#c9a35c"
WARM = "#f0d9a8"
WHITE = "#e8e4d8"
GRAY = "#9aa09a"
PAPER = "#d8d2bd"
GREEN = "#4b6b4a"
GREEN_L = "#5d7f5a"
GREEN_D = "#3a5539"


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
        dx, dy = abs(x1 - x0), abs(y1 - y0)
        sx = 1 if x0 < x1 else -1
        sy = 1 if y0 < y1 else -1
        err = dx - dy
        while True:
            self.px(x0, y0, c)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 > -dy:
                err -= dy
                x0 += sx
            if e2 < dx:
                err += dx
                y0 += sy

    def save(self, name):
        self.im.save(OUT / f"{name}.png")
        return name


# ---------------- 门 ----------------
def class_door(seed=0):
    """教室门 36×48：木框 + 上部玻璃 + 下部木纹 + 黄铜把手。比 32px 的主角高一截。"""
    s = Sprite(36, 48)
    s.rect(0, 0, 36, 48, WOOD_D)          # 门框
    s.rect(1, 1, 34, 46, WOOD)            # 门板
    s.rect(1, 1, 1, 46, WOOD_L)           # 左侧受光
    s.rect(34, 1, 1, 46, WOOD_D)
    # 玻璃
    s.rect(4, 4, 28, 13, "#7d8c8a")
    s.rect(4, 4, 28, 1, "#a8b4ae")
    s.rect(17, 4, 1, 13, WOOD_D)
    s.rect(4, 16, 28, 1, WOOD_D)
    # 玻璃反光
    s.rect(6, 6, 6, 1, "#c3cfc9")
    s.rect(6, 7, 3, 1, "#b3c1bb")
    # 下部木纹
    s.rect(4, 20, 28, 24, WOOD_L)
    s.rect(4, 20, 28, 1, WOOD_D)
    s.rect(4, 42, 28, 1, WOOD_D)
    rnd = random.Random(seed)
    for k in range(5):
        y = 24 + k * 4
        x0 = 6 + rnd.randint(0, 3)
        s.rect(x0, y, rnd.randint(12, 20), 1, C(WOOD, 200))
    # 把手
    s.rect(28, 36, 3, 3, BRASS)
    s.rect(28, 36, 3, 1, "#e2c281")
    return s.save("class_door")


# ---------------- 窗 ----------------
def window(seed=0):
    """走廊窗 32×26：木框 + 玻璃 + 窗外树影。"""
    s = Sprite(32, 26)
    s.rect(0, 0, 32, 26, WOOD_D)
    s.rect(2, 2, 28, 22, "#8fa3a0")
    s.rect(2, 2, 28, 1, "#b9c9c4")
    # 天空与树
    s.rect(2, 2, 28, 8, "#9fb3ae")
    s.rect(5, 11, 10, 11, GREEN)
    s.rect(18, 13, 8, 8, GREEN_L)
    s.rect(2, 22, 28, 2, "#7d8c8a")
    # 窗框十字
    s.rect(15, 2, 1, 22, WOOD_D)
    s.rect(2, 13, 28, 1, WOOD_D)
    # 外框高光
    s.rect(0, 0, 32, 1, WOOD_L)
    s.rect(0, 0, 1, 26, WOOD_L)
    return s.save("window")


# ---------------- 学习园地 ----------------
def notice_board(seed=0):
    """学习园地 82×32：木框 + 4 张纸。"""
    s = Sprite(82, 32)
    s.rect(0, 0, 82, 32, WOOD_D)
    s.rect(2, 2, 78, 28, WOOD)
    s.rect(2, 2, 78, 1, WOOD_L)
    rnd = random.Random(seed)
    for i in range(4):
        px = 6 + (i % 2) * 36
        py = 6 + (i // 2) * 13
        s.rect(px, py, 28, 10, PAPER)
        s.rect(px, py, 28, 1, WHITE)
        s.rect(px + 2, py + 3, rnd.randint(16, 22), 1, C(RED, 180))
        s.rect(px + 2, py + 6, rnd.randint(10, 16), 1, C(INK, 120))
    return s.save("notice_board")


# ---------------- 钟 ----------------
def clock():
    s = Sprite(14, 14)
    s.rect(0, 0, 14, 14, WHITE)
    s.rect(2, 2, 10, 10, TILE_L)
    s.rect(7, 4, 1, 4, INK)
    s.rect(7, 7, 4, 1, INK)
    s.rect(0, 0, 14, 1, WHITE)
    return s.save("clock")


# ---------------- 流动红旗 ----------------
def red_flag():
    s = Sprite(16, 14)
    s.rect(0, 0, 1, 14, IRON_L)
    for y in range(14):
        w = 14 - abs(7 - y) // 2
        s.rect(1, y, w, 1, RED)
    s.rect(1, 0, 14, 1, "#c0554b")
    s.rect(3, 4, 8, 1, "#e8cf9a")
    s.rect(3, 7, 6, 1, "#e8cf9a")
    return s.save("red_flag")


# ---------------- 厕所门牌 ----------------
def toilet_sign():
    s = Sprite(44, 13)
    s.rect(0, 0, 44, 13, "#39474d")
    s.rect(0, 0, 44, 1, TILE_L)
    s.rect(1, 1, 42, 1, "#4a5a61")
    return s.save("toilet_sign")


# ---------------- 校牌 ----------------
def school_sign():
    s = Sprite(28, 14)
    s.rect(0, 0, 28, 14, PAPER)
    s.rect(0, 0, 28, 1, WHITE)
    s.rect(0, 12, 28, 2, C(SHADOW, 120))
    return s.save("school_sign")


# ---------------- 铁栅门 ----------------
def gate_bars():
    """门洞铁栅 22×56。"""
    s = Sprite(22, 56)
    s.rect(0, 0, 22, 56, "#2a2f2c")
    for x in (3, 7, 11, 15, 19):
        s.rect(x, 0, 2, 56, IRON)
        s.rect(x, 0, 1, 56, IRON_L)
    s.rect(2, 4, 18, 2, IRON_L)
    s.rect(2, 48, 18, 2, IRON_L)
    return s.save("gate_bars")


# ---------------- 门卫室 ----------------
def guard_booth():
    """门卫室 34×28：小屋 + 暖灯窗 + 红檐。"""
    s = Sprite(34, 28)
    s.rect(0, 4, 34, 24, GREEN)
    s.rect(0, 4, 34, 1, GREEN_L)
    s.rect(2, 8, 30, 12, "#2c3634")
    s.rect(4, 10, 26, 8, WARM)
    s.rect(4, 10, 26, 1, "#fff0cc")
    s.rect(16, 10, 1, 8, C("#2c3634", 180))
    s.rect(0, 0, 34, 5, RED)
    s.rect(0, 0, 34, 1, "#c0554b")
    s.rect(0, 24, 34, 4, C(SHADOW, 140))
    return s.save("guard_booth")


# ---------------- 厕所隔间 ----------------
def toilet_stall(seed=0):
    """隔间内部 34×44：白瓷砖背墙 + 高位水箱 + 蹲坑，底部压一条地面带。"""
    s = Sprite(34, 44)
    # 白瓷砖背墙
    s.rect(0, 0, 34, 34, TILE)
    for y in range(0, 34, 8):
        s.rect(0, y, 34, 1, C(TILE_D, 190))
    for x in range(0, 34, 16):
        s.rect(x, 0, 1, 34, C(TILE_D, 110))
    s.rect(0, 0, 2, 44, C(SHADOW, 70))
    s.rect(32, 0, 2, 44, C(SHADOW, 70))
    # 墙脚 / 地面：压深一档，蹲坑才站得住
    s.rect(0, 33, 34, 1, C(TILE_D, 230))
    s.rect(0, 34, 34, 10, C("#a9aa9c", 255))
    for x in range(0, 34, 16):
        s.rect(x, 34, 1, 10, C(TILE_D, 150))
    s.rect(0, 34, 34, 1, C(SHADOW, 55))
    # 高位水箱：盖沿受光，右侧冲水管落到坑后
    s.rect(8, 5, 18, 7, "#cfcabb")
    s.rect(7, 4, 20, 1, WHITE)
    s.rect(8, 5, 18, 1, "#dedacb")
    s.rect(9, 11, 16, 1, TILE_D)
    s.rect(25, 6, 1, 5, C(TILE_D, 140))
    s.rect(23, 12, 2, 12, IRON_L)
    s.rect(24, 12, 1, 12, C(IRON_D, 130))
    s.rect(11, 12, 1, 5, C(IRON_L, 200))
    s.rect(11, 16, 2, 1, C(IRON_L, 200))
    # 蹲坑：外沿受光、盆内压深、后沿下水口、前沿脚踏
    s.rect(9, 24, 16, 14, "#d9d5c7")
    s.rect(9, 24, 16, 1, WHITE)
    s.rect(10, 25, 14, 12, "#cfcabb")
    s.rect(11, 26, 12, 9, "#b9c2b6")
    s.rect(12, 27, 10, 7, C(TILE_D, 255))
    s.rect(14, 27, 6, 3, SHADOW)
    s.rect(15, 28, 2, 1, C("#6f8f8a", 200))
    s.rect(10, 35, 3, 3, TILE_D)
    s.rect(21, 35, 3, 3, TILE_D)
    s.rect(9, 37, 16, 1, C(SHADOW, 90))
    s.rect(8, 38, 18, 4, C(SHADOW, 40))
    return s.save("toilet_stall")


def stall_door(seed=0):
    """隔间门 34×26：顶沿受光，下沿留缝，合页、插销。"""
    s = Sprite(34, 26)
    s.rect(0, 0, 34, 2, GREEN_L)
    s.rect(0, 0, 34, 1, C("#6f9169", 255))
    s.rect(0, 2, 34, 21, GREEN)
    s.rect(0, 2, 1, 21, GREEN_D)
    s.rect(33, 2, 1, 21, GREEN_D)
    # 合页
    s.rect(0, 5, 2, 3, IRON_D)
    s.rect(0, 5, 2, 1, IRON_L)
    s.rect(0, 14, 2, 3, IRON_D)
    s.rect(0, 14, 2, 1, IRON_L)
    # 插销
    s.rect(28, 11, 4, 2, BRASS)
    s.rect(31, 10, 2, 1, C(IRON_D, 220))
    # 下沿透光缝
    s.rect(0, 23, 34, 3, C(SHADOW, 150))
    s.rect(1, 23, 32, 1, C(SHADOW, 90))
    return s.save("stall_door")


def sink():
    """台盆 30×20：明装龙头 + 白瓷盆，盆内压深。"""
    s = Sprite(30, 20)
    # 龙头：立管、横臂、向下的出水口、把手
    s.rect(14, 1, 2, 9, IRON_L)
    s.rect(14, 1, 1, 9, IRON_D)
    s.rect(14, 1, 6, 2, IRON_L)
    s.rect(19, 1, 1, 4, IRON_L)
    s.rect(11, 1, 3, 1, IRON_L)
    # 台盆
    s.rect(2, 10, 26, 2, WHITE)
    s.rect(3, 12, 24, 5, "#b9c2b6")
    s.rect(5, 13, 20, 3, TILE_D)
    s.rect(14, 13, 2, 2, IRON_D)
    s.rect(2, 17, 26, 1, TILE_D)
    return s.save("sink")


def mirror():
    s = Sprite(30, 12)
    s.rect(0, 0, 30, 12, WOOD_D)
    s.rect(1, 1, 28, 10, "#7d8c8a")
    s.rect(1, 1, 28, 1, "#a8b4ae")
    s.rect(4, 3, 6, 6, C("#9fb3ae", 90))
    return s.save("mirror")


# ---------------- 道具 ----------------
def plant():
    """绿植 20×26：盆口是顶面，盆身是正面。"""
    s = Sprite(20, 26)
    s.rect(7, 0, 6, 5, GREEN_L)
    s.rect(3, 3, 7, 7, GREEN)
    s.rect(12, 4, 6, 7, GREEN)
    s.rect(5, 8, 4, 4, GREEN_L)
    s.rect(13, 9, 4, 3, GREEN_L)
    s.rect(9, 5, 1, 7, GREEN_D)
    s.rect(4, 13, 12, 4, "#b5764f")
    s.rect(4, 13, 12, 1, "#d09068")
    s.rect(5, 16, 10, 1, "#8f5a3c")
    s.rect(5, 17, 10, 7, "#8f5a3c")
    s.rect(5, 17, 1, 7, "#b5764f")
    s.rect(14, 17, 1, 7, "#6f442c")
    s.rect(5, 23, 10, 1, "#5c3723")
    return s.save("plant")


def bench():
    """长椅 44×24：坐板顶面 + 正面 + 两条腿，座位上搁一摞作业本。"""
    s = Sprite(44, 24)
    s.rect(0, 0, 44, 8, WOOD_L)
    s.rect(0, 0, 44, 1, "#a07852")
    s.rect(0, 7, 44, 1, WOOD_D)
    s.rect(0, 8, 44, 4, WOOD)
    s.rect(0, 11, 44, 1, WOOD_D)
    for x in (3, 37):
        s.rect(x, 12, 4, 11, WOOD_D)
        s.rect(x, 12, 1, 11, WOOD)
    s.rect(7, 17, 30, 2, WOOD_D)
    for i, col in enumerate(["#c9a35c", "#a33b34", "#d8d2bd"]):
        s.rect(6, 2 + i * 2, 14, 2, col)
    return s.save("bench")


def dispenser():
    """饮水机 16×30：桶装水 + 顶面 + 机身。"""
    s = Sprite(16, 30)
    s.rect(5, 0, 6, 2, "#8fa8b4")
    s.rect(4, 2, 8, 5, "#6c8290")
    s.rect(5, 2, 6, 1, "#a8c0c8")
    s.rect(1, 7, 14, 5, "#e2ded0")
    s.rect(1, 7, 14, 1, WHITE)
    s.rect(1, 12, 14, 15, "#cfcabb")
    s.rect(1, 12, 1, 15, WHITE)
    s.rect(14, 12, 1, 15, "#a8a496")
    s.rect(4, 15, 8, 4, "#8fa8b4")
    s.rect(4, 22, 8, 3, "#b8b4a6")
    s.rect(1, 27, 14, 2, "#9a968a")
    return s.save("dispenser")


def extinguisher():
    """灭火器 8×17。"""
    s = Sprite(8, 17)
    s.rect(1, 3, 6, 14, RED)
    s.rect(1, 3, 1, 14, "#c0554b")
    s.rect(2, 0, 4, 3, IRON_D)
    s.rect(2, 6, 4, 3, WHITE)
    s.rect(1, 16, 6, 1, "#5c1c19")
    return s.save("extinguisher")


def trash_can():
    """垃圾桶 16×24：圆筒，桶口是顶面。"""
    s = Sprite(16, 24)
    s.rect(1, 0, 14, 4, "#8d9490")
    s.rect(3, 1, 10, 2, "#5a615f")
    s.rect(1, 0, 14, 1, "#a5aaa4")
    s.rect(1, 4, 14, 17, "#7c8481")
    s.rect(1, 4, 2, 17, "#8d9490")
    s.rect(13, 4, 2, 17, "#5a615f")
    s.rect(3, 7, 10, 1, "#6a716d")
    s.rect(3, 11, 10, 1, "#6a716d")
    s.rect(1, 21, 14, 2, "#4a504f")
    return s.save("trash_can")


def backpack():
    """书包 14×16。"""
    s = Sprite(14, 16)
    s.rect(1, 0, 12, 5, "#a33b34")
    s.rect(1, 0, 12, 1, "#c0554b")
    s.rect(1, 5, 12, 9, "#8a2f2a")
    s.rect(1, 5, 2, 9, "#a33b34")
    s.rect(11, 5, 2, 9, "#6f2420")
    s.rect(4, 7, 6, 4, "#c9a35c")
    s.rect(4, 7, 6, 1, "#e2c281")
    s.rect(1, 13, 12, 1, "#5c1c19")
    return s.save("backpack")


def mop_bucket():
    """拖把桶 16×28：桶口顶面 + 桶身 + 拖把杆。"""
    s = Sprite(16, 28)
    s.rect(11, 0, 2, 14, "#8a6547")
    s.rect(10, 12, 4, 3, "#6b4a34")
    s.rect(1, 14, 14, 4, "#5d7f5a")
    s.rect(1, 14, 14, 1, "#7a9773")
    s.rect(2, 18, 12, 8, "#4b6b4a")
    s.rect(2, 18, 2, 8, "#5d7f5a")
    s.rect(12, 18, 2, 8, "#3a5539")
    s.rect(2, 25, 12, 1, "#2f442e")
    return s.save("mop_bucket")


def bucket():
    """水桶 14×18。"""
    s = Sprite(14, 18)
    s.rect(1, 0, 12, 4, "#8d9490")
    s.rect(1, 0, 12, 1, "#a5aaa4")
    s.rect(2, 4, 10, 13, "#7c8481")
    s.rect(2, 4, 2, 13, "#8d9490")
    s.rect(10, 4, 2, 13, "#5a615f")
    s.rect(2, 16, 10, 1, "#4a504f")
    return s.save("bucket")


def chairs():
    """两把并排的椅子 30×26：靠背 + 椅面 + 腿。"""
    s = Sprite(30, 26)
    frame = "#4a504f"
    for x in (2, 16):
        s.rect(x, 0, 2, 14, frame)
        s.rect(x + 10, 0, 2, 14, frame)
        s.rect(x, 0, 12, 2, "#5a615f")
        s.rect(x, 8, 12, 1, "#5a615f")
        s.rect(x, 12, 12, 4, WOOD)
        s.rect(x, 12, 12, 1, WOOD_L)
        s.rect(x, 15, 12, 1, WOOD_D)
        s.rect(x + 1, 16, 2, 10, frame)
        s.rect(x + 9, 16, 2, 10, frame)
    return s.save("chairs")


def box():
    """纸箱 18×16：顶面 + 正面 + 胶带。"""
    s = Sprite(18, 16)
    s.rect(0, 0, 18, 6, "#b08a5e")
    s.rect(0, 0, 18, 1, "#c9a276")
    s.rect(0, 6, 18, 10, "#96744c")
    s.rect(0, 6, 1, 10, "#b08a5e")
    s.rect(17, 6, 1, 10, "#7a5c3a")
    s.rect(8, 0, 2, 16, "#c9a276")
    s.rect(0, 6, 18, 1, "#7a5c3a")
    s.rect(0, 15, 18, 1, "#6a4e30")
    return s.save("box")


def wet_sign():
    """小心地滑牌 14×22。"""
    s = Sprite(14, 22)
    s.rect(2, 0, 10, 3, "#c9a35c")
    s.rect(2, 3, 10, 16, "#e2c281")
    s.rect(2, 3, 1, 16, "#f0d9a8")
    s.rect(11, 3, 1, 16, "#b08a3e")
    s.rect(2, 19, 10, 3, "#8a6a2e")
    s.rect(6, 6, 2, 7, "#7a2622")
    s.rect(6, 15, 2, 2, "#7a2622")
    return s.save("wet_sign")


def hose_cabinet():
    """消防栓箱 18×24。"""
    s = Sprite(18, 24)
    s.rect(0, 0, 18, 24, "#7a2622")
    s.rect(1, 1, 16, 22, "#a33b34")
    s.rect(1, 1, 16, 1, "#c0554b")
    s.rect(3, 4, 12, 12, "#7d8c8a")
    s.rect(3, 4, 12, 1, "#a8b4ae")
    s.rect(5, 6, 8, 1, "#c3cfc9")
    s.rect(3, 18, 12, 3, "#c9a35c")
    return s.save("hose_cabinet")


def poster():
    """墙上海报 20×26。"""
    s = Sprite(20, 26)
    s.rect(0, 0, 20, 26, "#d8d2bd")
    s.rect(0, 0, 20, 1, WHITE)
    s.rect(2, 2, 16, 8, "#a33b34")
    s.rect(3, 3, 14, 6, "#c0554b")
    for i in range(4):
        s.rect(2, 13 + i * 3, 12 - i * 2, 1, "#8a8578")
    s.rect(0, 25, 20, 1, "#a8a496")
    return s.save("poster")


def duty_roster():
    s = Sprite(22, 12)
    s.rect(0, 0, 22, 12, PAPER)
    s.rect(0, 0, 22, 1, WHITE)
    s.rect(2, 4, 18, 1, C(INK, 110))
    s.rect(2, 7, 14, 1, C(INK, 90))
    return s.save("duty_roster")


def paper_towel():
    s = Sprite(6, 10)
    s.rect(0, 0, 6, 10, "#cfcabb")
    s.rect(0, 4, 6, 2, TILE_D)
    return s.save("paper_towel")


def corridor_wall():
    """下半墙 / 隔墙用的竖条墙板 16×32，可平铺。"""
    s = Sprite(16, 32)
    s.rect(0, 0, 16, 32, GREEN)
    for x in range(0, 16, 8):
        s.rect(x, 0, 1, 32, GREEN_D)
        s.rect(x + 1, 0, 1, 32, GREEN_L)
    s.rect(0, 0, 16, 1, "#6d7a6d")
    s.rect(0, 29, 16, 3, C(SHADOW, 200))
    return s.save("corridor_wall")


def partition():
    """走廊/厕所隔墙 12×128，竖条 + 边缘高光。"""
    s = Sprite(12, 128)
    s.rect(0, 0, 12, 128, GREEN_D)
    s.rect(0, 0, 1, 128, C(SHADOW, 200))
    s.rect(11, 0, 1, 128, C(GREEN_L, 180))
    for y in range(0, 128, 16):
        s.rect(1, y, 10, 1, C(GREEN, 120))
    return s.save("partition")


def door_plate():
    """班牌 16×6。"""
    s = Sprite(16, 6)
    s.rect(0, 0, 16, 6, PAPER)
    s.rect(0, 0, 16, 1, WHITE)
    return s.save("door_plate")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    made = [
        class_door(), window(), notice_board(), clock(), red_flag(),
        toilet_sign(), school_sign(), gate_bars(), guard_booth(),
        toilet_stall(), stall_door(), sink(), mirror(),
        plant(), bench(), dispenser(), extinguisher(), trash_can(),
        backpack(), duty_roster(), mop_bucket(), paper_towel(),
        corridor_wall(), partition(), door_plate(),
        bucket(), chairs(), box(), wet_sign(), hose_cabinet(), poster(),
    ]
    for name in made:
        im = Image.open(OUT / f"{name}.png")
        print(f"{name:16s} {im.width}×{im.height}")


if __name__ == "__main__":
    main()
