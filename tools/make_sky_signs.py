#!/usr/bin/env python3
"""生成街区的天空渐变和招牌底板贴图。

用法：python3 tools/make_sky_signs.py
输出：assets/backdrops/sky_alley.png、sky_dusk.png
      assets/props/sign_arcade.png、sign_netbar.png、sign_notice.png
"""

import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SKY_OUT = ROOT / "assets" / "backdrops"
PROP_OUT = ROOT / "assets" / "props"

RED = "#a33b34"
RED_D = "#7a2622"
SHADOW = "#1e232c"
IRON_L = "#7c8481"
WHITE = "#e8e4d8"


def C(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def sample(stops, y):
    for i in range(len(stops) - 1):
        y0, c0 = stops[i]
        y1, c1 = stops[i + 1]
        if y0 <= y <= y1:
            t = (y - y0) / max(1, y1 - y0)
            return lerp(c0, c1, t)
    return stops[-1][1]


def sky(name, stops):
    """480×76 的竖直渐变，4×4 有序抖动，避免色带。"""
    w, h = 480, 76
    im = Image.new("RGBA", (w, h))
    bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
    for y in range(h):
        base = sample(stops, y)
        for x in range(w):
            d = (bayer[y % 4][x % 4] / 16.0 - 0.5) * 2.2
            col = tuple(max(0, min(255, int(c + d))) for c in base) + (255,)
            im.putpixel((x, y), col)
    SKY_OUT.mkdir(parents=True, exist_ok=True)
    im.save(SKY_OUT / f"{name}.png")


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

    def save(self, name):
        PROP_OUT.mkdir(parents=True, exist_ok=True)
        self.im.save(PROP_OUT / f"{name}.png")
        return name


def sign_board(name, w, h):
    """招牌底板：暗底竖向渐变 + 上下红边 + 四角螺栓 + 几道划痕。"""
    s = Sprite(w, h)
    top = (42, 34, 38)
    bot = (36, 28, 34)
    for y in range(h):
        c = lerp(top, bot, y / max(1, h - 1))
        s.rect(0, y, w, 1, c + (255,))
    s.rect(0, 0, w, 2, RED)
    s.rect(0, 0, w, 1, (184, 80, 63, 255))
    s.rect(0, h - 2, w, 2, RED_D)
    s.rect(0, 2, w, 1, (20, 16, 18, 140))
    # 四角螺栓
    for (bx, by) in [(3, 4), (w - 5, 4), (3, h - 6), (w - 5, h - 6)]:
        s.rect(bx, by, 2, 2, IRON_L)
        s.px(bx, by, WHITE)
    # 划痕
    for (x, y, ln) in [(w // 5, h - 7, 9), (w // 2, 5, 6), (w - w // 4, h - 9, 7)]:
        s.rect(x, y, ln, 1, (20, 16, 18, 90))
    return s.save(name)


def glow(name, rgb, w=48, h=36):
    """柔光块：中心亮、边缘透明，用来叠在屏幕前面做呼吸光。"""
    im = Image.new("RGBA", (w, h))
    for y in range(h):
        for x in range(w):
            dx = (x - (w - 1) / 2) / (w / 2)
            dy = (y - (h - 1) / 2) / (h / 2)
            d = min(1.0, math.hypot(dx, dy))
            a = int((1.0 - d) ** 2 * 110)
            im.putpixel((x, y), rgb + (a,))
    PROP_OUT.mkdir(parents=True, exist_ok=True)
    im.save(PROP_OUT / f"{name}.png")
    return name


def sign_notice():
    """告示纸：旧纸 + 顶部高光 + 右下红章。"""
    w, h = 104, 22
    s = Sprite(w, h)
    s.rect(0, 0, w, h, (216, 210, 189, 255))
    s.rect(0, 0, w, 1, WHITE)
    s.rect(0, h - 1, w, 1, (176, 168, 148, 255))
    # 纸张右下角的红章
    s.rect(w - 14, h - 12, 8, 8, (163, 59, 52, 217))
    s.rect(w - 12, h - 10, 4, 4, (216, 210, 189, 200))
    return s.save("sign_notice")


def main():
    sky("sky_alley", [(0, (28, 33, 48)), (40, (35, 42, 58)), (76, (43, 50, 66))])
    sky("sky_dusk", [(0, (28, 33, 48)), (44, (43, 50, 66)), (66, (74, 63, 66)), (76, (90, 74, 70))])
    sign_board("sign_arcade", 252, 32)
    sign_board("sign_netbar", 146, 30)
    sign_notice()
    glow("glow_warm", (240, 217, 168))
    glow("glow_cool", (140, 174, 199))
    print("sky + signs + glow done")


if __name__ == "__main__":
    main()
