#!/usr/bin/env python3
"""星露谷规格样板：主角 32×32 四向三帧 + 16px 瓦片 + 一屏走廊。"""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs/design/sample"
OUT.mkdir(parents=True, exist_ok=True)

INK = (42, 30, 24, 255)
SKIN = (240, 192, 144, 255)
SKIN_D = (208, 144, 96, 255)
SKIN_L = (248, 216, 176, 255)
HAIR = (58, 42, 32, 255)
HAIR_D = (36, 24, 16, 255)
HAIR_L = (90, 64, 48, 255)
JACKET = (74, 122, 176, 255)
JACKET_L = (106, 154, 208, 255)
JACKET_D = (47, 79, 122, 255)
WHITE = (248, 240, 224, 255)
WHITE_D = (216, 200, 168, 255)
PANTS = (47, 79, 122, 255)
PANTS_D = (31, 53, 80, 255)
SHOE = (240, 232, 208, 255)
SHOE_D = (160, 144, 128, 255)
PACK = (192, 74, 58, 255)
PACK_D = (138, 42, 36, 255)
PACK_L = (224, 106, 74, 255)


def r(d, x, y, w, h, c):
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=c)


def outline(body):
    a = body.getchannel("A")
    grown = a.filter(ImageFilter.MaxFilter(3))
    base = Image.new("RGBA", body.size, INK)
    base.putalpha(grown)
    return Image.alpha_composite(base, body)


def legs_down(d, frame):
    if frame == 0:
        xs = [(11, 25), (17, 25)]
    elif frame == 1:
        xs = [(10, 25), (18, 25)]
    else:
        xs = [(12, 25), (16, 25)]
    for i, (x, y) in enumerate(xs):
        r(d, x, y, 4, 6, PANTS if i == 0 else PANTS_D)
        r(d, x, y, 1, 5, JACKET_D)
        r(d, x - 1, y + 4, 6, 3, SHOE)
        r(d, x - 1, y + 6, 6, 1, SHOE_D)
        r(d, x, y + 4, 4, 1, WHITE)


def legs_side(d, frame):
    if frame == 0:
        xs = [(13, 25), (17, 25)]
    elif frame == 1:
        xs = [(11, 25), (18, 25)]
    else:
        xs = [(14, 25), (16, 25)]
    r(d, xs[0][0], xs[0][1], 4, 6, PANTS_D)
    r(d, xs[0][0] - 1, xs[0][1] + 4, 6, 3, SHOE_D)
    r(d, xs[1][0], xs[1][1], 4, 6, PANTS)
    r(d, xs[1][0] - 1, xs[1][1] + 4, 6, 3, SHOE)
    r(d, xs[1][0] - 1, xs[1][1] + 6, 6, 1, SHOE_D)


def head_down(d):
    # 脖子
    r(d, 14, 13, 4, 2, SKIN_D)
    # 脸
    r(d, 10, 2, 12, 12, SKIN)
    r(d, 10, 2, 1, 10, SKIN_L)
    # 头发
    r(d, 9, 1, 14, 5, HAIR)
    r(d, 9, 5, 2, 7, HAIR)
    r(d, 21, 5, 2, 7, HAIR)
    r(d, 11, 5, 2, 1, HAIR)
    r(d, 14, 5, 3, 1, HAIR)
    r(d, 18, 5, 2, 1, HAIR)
    r(d, 10, 1, 3, 1, HAIR_L)
    r(d, 19, 2, 2, 1, HAIR_L)
    # 眼睛
    r(d, 13, 7, 2, 2, WHITE)
    r(d, 18, 7, 2, 2, WHITE)
    r(d, 14, 8, 1, 1, INK)
    r(d, 19, 8, 1, 1, INK)
    r(d, 13, 6, 2, 1, HAIR_D)
    r(d, 18, 6, 2, 1, HAIR_D)
    # 嘴
    r(d, 15, 10, 2, 1, SKIN_D)
    # 耳朵
    r(d, 9, 8, 1, 2, SKIN_D)
    r(d, 22, 8, 1, 2, SKIN_D)


def head_up(d):
    r(d, 14, 12, 4, 2, SKIN_D)
    r(d, 9, 1, 14, 12, HAIR)
    r(d, 9, 5, 2, 8, HAIR)
    r(d, 21, 5, 2, 8, HAIR)
    r(d, 10, 1, 3, 1, HAIR_L)
    r(d, 19, 2, 2, 1, HAIR_L)
    r(d, 12, 10, 8, 1, HAIR_D)


def head_side(d):
    r(d, 14, 13, 4, 2, SKIN_D)
    r(d, 10, 2, 12, 12, SKIN)
    r(d, 10, 2, 1, 10, SKIN_L)
    # 后脑 + 顶部
    r(d, 9, 1, 13, 5, HAIR)
    r(d, 9, 5, 4, 8, HAIR)
    r(d, 13, 5, 3, 1, HAIR)
    r(d, 10, 1, 3, 1, HAIR_L)
    # 鼻子 + 嘴
    r(d, 21, 8, 2, 2, SKIN)
    r(d, 21, 10, 1, 1, SKIN_D)
    r(d, 20, 10, 1, 1, SKIN_D)
    # 眼睛
    r(d, 18, 7, 2, 2, WHITE)
    r(d, 19, 8, 1, 1, INK)
    r(d, 18, 6, 2, 1, HAIR_D)
    # 耳朵
    r(d, 13, 8, 1, 2, SKIN_D)


def body_down(d):
    r(d, 10, 14, 12, 11, JACKET)
    r(d, 10, 14, 2, 10, JACKET_L)
    r(d, 20, 14, 2, 10, JACKET_D)
    r(d, 13, 14, 6, 8, WHITE)
    r(d, 13, 14, 6, 1, WHITE_D)
    r(d, 15, 15, 1, 7, JACKET_D)
    r(d, 12, 14, 1, 7, PACK_D)
    r(d, 19, 14, 1, 7, PACK_D)
    r(d, 12, 17, 1, 1, PACK_L)
    r(d, 19, 17, 1, 1, PACK_L)
    r(d, 7, 15, 3, 8, JACKET)
    r(d, 22, 15, 3, 8, JACKET_D)
    r(d, 7, 22, 3, 1, WHITE_D)
    r(d, 22, 22, 3, 1, WHITE_D)
    r(d, 7, 23, 3, 2, SKIN)
    r(d, 22, 23, 3, 2, SKIN_D)
    r(d, 10, 24, 12, 1, JACKET_D)


def body_up(d):
    r(d, 10, 14, 12, 11, JACKET_D)
    r(d, 7, 15, 3, 8, JACKET)
    r(d, 22, 15, 3, 8, JACKET_D)
    r(d, 7, 23, 3, 2, SKIN)
    r(d, 22, 23, 3, 2, SKIN_D)
    # 书包
    r(d, 10, 14, 12, 10, PACK)
    r(d, 10, 14, 12, 3, PACK_D)
    r(d, 13, 19, 6, 4, PACK_D)
    r(d, 14, 20, 4, 1, PACK_L)
    r(d, 11, 14, 1, 3, PACK_L)
    r(d, 20, 14, 1, 3, PACK_L)
    r(d, 10, 23, 12, 1, PACK_D)


def body_side(d):
    r(d, 12, 14, 9, 11, JACKET)
    r(d, 12, 14, 1, 10, JACKET_L)
    r(d, 20, 14, 1, 10, JACKET_D)
    r(d, 13, 14, 6, 1, WHITE)
    r(d, 13, 15, 1, 7, WHITE)
    r(d, 19, 15, 3, 8, JACKET)
    r(d, 21, 15, 1, 7, JACKET_D)
    r(d, 19, 23, 3, 2, SKIN)
    # 书包
    r(d, 7, 14, 5, 9, PACK)
    r(d, 7, 14, 5, 2, PACK_D)
    r(d, 8, 20, 3, 2, PACK_D)
    r(d, 11, 15, 1, 7, PACK_D)


def frame(direction, frame_idx):
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if direction == 0:
        legs_down(d, frame_idx)
        body_down(d)
        head_down(d)
    elif direction == 1:
        legs_down(d, frame_idx)
        body_up(d)
        head_up(d)
    else:
        legs_side(d, frame_idx)
        body_side(d)
        head_side(d)
    im = outline(im)
    if direction == 3:
        im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    return im


def make_player():
    # 4 方向 × 3 帧
    sheet = Image.new("RGBA", (32 * 3, 32 * 4), (0, 0, 0, 0))
    for row in range(4):
        for col in range(3):
            sheet.paste(frame(row, col), (col * 32, row * 32))
    sheet.save(OUT / "player_sheet.png")
    # 放大预览
    scale = 8
    prev = Image.new("RGB", (32 * 3 * scale + 80, 32 * 4 * scale + 40), (26, 20, 16))
    prev.paste(sheet.resize((32 * 3 * scale, 32 * 4 * scale), Image.Resampling.NEAREST), (40, 20), sheet.resize((32 * 3 * scale, 32 * 4 * scale), Image.Resampling.NEAREST))
    prev.save(OUT / "player_sheet_preview.png")
    return sheet


if __name__ == "__main__":
    make_player()
    print("saved", OUT / "player_sheet.png")


# ---------- 瓦片 ----------
def tile_plaster():
    im = Image.new("RGBA", (16, 16), (242, 226, 192, 255))
    d = ImageDraw.Draw(im)
    r(d, 0, 0, 16, 1, (255, 240, 208, 255))
    r(d, 0, 0, 1, 16, (255, 240, 208, 255))
    r(d, 0, 15, 16, 1, (216, 200, 168, 255))
    r(d, 15, 0, 1, 16, (216, 200, 168, 255))
    r(d, 4, 5, 5, 1, (226, 208, 174, 255))
    r(d, 10, 11, 3, 1, (226, 208, 174, 255))
    r(d, 6, 12, 1, 2, (226, 208, 174, 255))
    return im


def tile_wainscot():
    im = Image.new("RGBA", (16, 16), (74, 122, 74, 255))
    d = ImageDraw.Draw(im)
    r(d, 0, 0, 16, 2, (255, 240, 208, 255))
    r(d, 0, 2, 16, 1, (42, 30, 24, 255))
    r(d, 0, 3, 16, 11, (74, 122, 74, 255))
    r(d, 0, 3, 1, 11, (106, 154, 90, 255))
    r(d, 15, 3, 1, 11, (47, 85, 53, 255))
    r(d, 8, 3, 1, 11, (58, 98, 58, 255))
    r(d, 0, 14, 16, 2, (47, 85, 53, 255))
    r(d, 2, 6, 4, 1, (90, 138, 90, 255))
    r(d, 10, 9, 3, 1, (90, 138, 90, 255))
    return im


def tile_terrazzo(variant=0):
    im = Image.new("RGBA", (16, 16), (201, 160, 106, 255))
    d = ImageDraw.Draw(im)
    r(d, 0, 0, 16, 1, (168, 122, 74, 255))
    r(d, 0, 0, 1, 16, (168, 122, 74, 255))
    spots = [
        [(3, 4), (9, 2), (12, 9), (6, 12), (14, 5)],
        [(2, 9), (7, 5), (11, 12), (14, 8), (5, 2)],
        [(4, 2), (10, 6), (13, 13), (7, 9), (2, 13)],
    ][variant % 3]
    for i, (x, y) in enumerate(spots):
        r(d, x, y, 1, 1, (224, 189, 138, 255) if i % 2 else (122, 84, 52, 255))
    r(d, 8, 8, 2, 1, (168, 122, 74, 255))
    return im


def prop_door():
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r(d, 0, 0, 32, 32, (42, 30, 24, 255))
    r(d, 1, 1, 30, 30, (90, 58, 36, 255))
    r(d, 3, 3, 26, 26, (138, 90, 58, 255))
    r(d, 5, 5, 22, 10, (159, 208, 208, 255))
    r(d, 5, 5, 22, 1, (216, 240, 232, 255))
    r(d, 15, 5, 1, 10, (90, 58, 36, 255))
    r(d, 5, 14, 22, 1, (90, 58, 36, 255))
    r(d, 5, 18, 22, 8, (176, 122, 74, 255))
    r(d, 5, 18, 22, 1, (90, 58, 36, 255))
    r(d, 5, 18, 1, 8, (176, 122, 74, 255))
    r(d, 26, 18, 1, 8, (90, 58, 36, 255))
    r(d, 25, 21, 2, 2, (232, 192, 96, 255))
    r(d, 8, 2, 16, 1, (255, 240, 208, 255))
    r(d, 10, 3, 12, 2, (42, 30, 24, 255))
    return im


def prop_window():
    im = Image.new("RGBA", (32, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r(d, 0, 0, 32, 24, (90, 58, 36, 255))
    r(d, 2, 2, 28, 20, (159, 208, 208, 255))
    r(d, 2, 2, 28, 1, (216, 240, 232, 255))
    r(d, 15, 2, 1, 20, (90, 58, 36, 255))
    r(d, 2, 11, 28, 1, (90, 58, 36, 255))
    r(d, 4, 13, 9, 9, (74, 122, 74, 255))
    r(d, 18, 15, 7, 7, (106, 154, 90, 255))
    r(d, 0, 22, 32, 2, (58, 42, 32, 255))
    return im


def make_tiles():
    tiles = {
        "plaster": tile_plaster(),
        "wainscot": tile_wainscot(),
        "terrazzo0": tile_terrazzo(0),
        "terrazzo1": tile_terrazzo(1),
        "terrazzo2": tile_terrazzo(2),
        "door": prop_door(),
        "window": prop_window(),
    }
    for k, v in tiles.items():
        v.save(OUT / f"tile_{k}.png")
    # 瓦片预览：4x
    preview = Image.new("RGB", (16 * 5 * 6 + 20, 32 * 2 * 6 + 20), (26, 20, 16))
    names = ["plaster", "wainscot", "terrazzo0", "terrazzo1", "terrazzo2"]
    for i, n in enumerate(names):
        t = tiles[n].resize((96, 96), Image.Resampling.NEAREST)
        preview.paste(t, (10 + i * 100, 10), t)
    door = tiles["door"].resize((192, 192), Image.Resampling.NEAREST)
    preview.paste(door, (10, 110), door)
    win = tiles["window"].resize((192, 144), Image.Resampling.NEAREST)
    preview.paste(win, (220, 110), win)
    preview.save(OUT / "tiles_preview.png")
    return tiles


# ---------- 样板场景 ----------
FONT_PATH = str(ROOT / "assets/fonts/ark12.ttf")


def font(size=12):
    return ImageFont.truetype(FONT_PATH, size)


def tile_row(im, tile, y, x0=0, x1=480):
    for x in range(x0, x1, 16):
        im.paste(tile, (x, y), tile)


def make_sample(tiles, sheet):
    im = Image.new("RGBA", (480, 270), (42, 30, 24, 255))
    d = ImageDraw.Draw(im)
    # 上墙
    for y in (26, 42, 58):
        tile_row(im, tiles["plaster"], y)
    tile_row(im, tiles["wainscot"], 74)
    # 下墙
    for y in (204, 220):
        tile_row(im, tiles["wainscot"] if y == 220 else tiles["plaster"], y)
    # 地面
    for y in range(90, 204, 16):
        for x in range(0, 480, 16):
            im.paste(tiles["terrazzo" + str((x // 16 + y // 16) % 3)], (x, y))
    # 地毯
    d.rectangle([38, 130, 442, 160], fill=(138, 42, 36, 255))
    d.rectangle([40, 132, 440, 158], fill=(192, 74, 58, 255))
    d.rectangle([40, 132, 440, 133], fill=(224, 106, 74, 255))
    for x in range(44, 440, 12):
        d.rectangle([x, 134, x + 1, 156], fill=(138, 42, 36, 255))
    # 门 / 窗 / 学习园地 / 横幅
    im.paste(tiles["door"], (120, 58), tiles["door"])
    im.paste(tiles["window"], (180, 34), tiles["window"])
    d.rectangle([300, 34, 364, 66], fill=(42, 30, 24, 255))
    d.rectangle([302, 36, 362, 64], fill=(176, 122, 74, 255))
    for i in range(4):
        px, py = 306 + (i % 2) * 28, 40 + (i // 2) * 12
        d.rectangle([px, py, px + 22, py + 8], fill=(248, 240, 224, 255))
        d.rectangle([px + 2, py + 3, px + 18, py + 3], fill=(192, 74, 58, 255))
    d.rectangle([26, 26, 454, 42], fill=(192, 74, 58, 255))
    d.rectangle([26, 26, 454, 27], fill=(224, 106, 74, 255))
    for x in range(36, 454, 40):
        d.rectangle([x, 28, x + 1, 40], fill=(138, 42, 36, 255))
    d.text((240, 28), "好好学习    天天向上", font=font(12), fill=(232, 192, 96, 255), anchor="ma")
    # 钟 / 旗
    d.rectangle([272, 50, 286, 64], fill=(255, 240, 208, 255))
    d.rectangle([274, 52, 284, 62], fill=(159, 208, 208, 255))
    d.rectangle([278, 54, 279, 59], fill=(42, 30, 24, 255))
    d.polygon([(380, 40), (396, 40), (388, 54)], fill=(192, 74, 58, 255))
    # 长椅 / 绿植 / 书包 / 球
    d.rectangle([60, 176, 104, 180], fill=(176, 122, 74, 255))
    d.rectangle([60, 180, 104, 188], fill=(138, 90, 58, 255))
    d.rectangle([64, 188, 67, 196], fill=(90, 58, 36, 255))
    d.rectangle([97, 188, 100, 196], fill=(90, 58, 36, 255))
    d.rectangle([420, 176, 434, 188], fill=(138, 90, 58, 255))
    d.rectangle([422, 168, 430, 176], fill=(74, 122, 74, 255))
    d.rectangle([416, 172, 421, 177], fill=(106, 154, 90, 255))
    d.rectangle([432, 172, 437, 177], fill=(106, 154, 90, 255))
    d.rectangle([150, 176, 166, 188], fill=(192, 74, 58, 255))
    d.rectangle([153, 173, 163, 176], fill=(138, 42, 36, 255))
    d.rectangle([280, 184, 292, 196], fill=(176, 122, 74, 255))
    d.rectangle([282, 186, 290, 194], fill=(138, 90, 58, 255))
    # 角色
    player = sheet.crop((0, 0, 32, 32))
    im.paste(player, (224, 158), player)
    # 角色影子
    d.ellipse([226, 188, 254, 196], fill=(42, 30, 24, 70))
    # 窗光 / 暗角
    light = Image.new("RGBA", (480, 270), (0, 0, 0, 0))
    ld = ImageDraw.Draw(light)
    ld.polygon([(180, 58), (212, 58), (300, 204), (200, 204)], fill=(255, 220, 160, 18))
    ld.rectangle([60, 90, 180, 140], fill=(255, 220, 160, 12))
    im.alpha_composite(light)
    # HUD
    d.rectangle([0, 0, 480, 26], fill=(106, 74, 42, 255))
    d.rectangle([0, 0, 480, 3], fill=(138, 106, 58, 255))
    d.rectangle([0, 25, 480, 26], fill=(232, 192, 96, 255))
    d.text((8, 7), "08:13", font=font(12), fill=(248, 240, 224, 255))
    d.text((52, 8), "周三 早读", font=font(10), fill=(200, 176, 144, 255))
    d.text((166, 8), "目标：别出声", font=font(10), fill=(232, 192, 96, 255))
    # 三个铜框
    for x, icon, val in [(296, "heart", "100"), (342, "coin", "12"), (390, "smile", "50")]:
        d.rectangle([x, 4, x + 40, 22], fill=(90, 58, 36, 255))
        d.rectangle([x + 1, 5, x + 39, 21], fill=(106, 74, 42, 255))
        d.rectangle([x + 1, 5, x + 39, 6], fill=(138, 106, 58, 255))
        if icon == "heart":
            d.rectangle([x + 6, 8, x + 7, 9], fill=(192, 74, 58, 255))
            d.rectangle([x + 10, 8, x + 11, 9], fill=(192, 74, 58, 255))
            d.rectangle([x + 5, 9, x + 12, 11], fill=(192, 74, 58, 255))
            d.rectangle([x + 6, 11, x + 11, 12], fill=(192, 74, 58, 255))
            d.rectangle([x + 7, 12, x + 10, 13], fill=(192, 74, 58, 255))
        elif icon == "coin":
            d.rectangle([x + 8, 7, x + 11, 8], fill=(232, 192, 96, 255))
            d.rectangle([x + 7, 8, x + 12, 13], fill=(232, 192, 96, 255))
            d.rectangle([x + 9, 9, x + 10, 12], fill=(176, 122, 74, 255))
        else:
            d.rectangle([x + 7, 7, x + 12, 8], fill=(232, 192, 96, 255))
            d.rectangle([x + 6, 8, x + 13, 12], fill=(232, 192, 96, 255))
            d.rectangle([x + 7, 12, x + 12, 13], fill=(232, 192, 96, 255))
            d.rectangle([x + 8, 9, x + 9, 10], fill=(42, 30, 24, 255))
            d.rectangle([x + 11, 9, x + 12, 10], fill=(42, 30, 24, 255))
        d.text((x + 16, 6), val, font=font(12), fill=(248, 240, 224, 255))
    # 对话框
    d.rectangle([0, 236, 480, 270], fill=(106, 74, 42, 255))
    d.rectangle([0, 236, 480, 238], fill=(90, 58, 36, 255))
    d.rectangle([0, 237, 480, 238], fill=(232, 192, 96, 255))
    d.rectangle([2, 238, 478, 268], fill=(244, 228, 192, 255))
    d.rectangle([2, 238, 478, 239], fill=(216, 192, 154, 255))
    # 头像
    d.rectangle([6, 239, 34, 267], fill=(90, 58, 36, 255))
    d.rectangle([8, 241, 32, 265], fill=(216, 192, 154, 255))
    head = sheet.crop((10, 1, 22, 13)).resize((24, 24), Image.Resampling.NEAREST)
    im.paste(head, (8, 241), head)
    d.rectangle([40, 239, 82, 250], fill=(192, 74, 58, 255))
    d.text((42, 240), "花永奇", font=font(10), fill=(248, 240, 224, 255))
    d.text((86, 239), "走廊里没人。", font=font(12), fill=(42, 30, 24, 255))
    d.text((86, 254), "目标：别出声", font=font(8), fill=(120, 96, 70, 255))
    d.rectangle([166, 255, 346, 259], fill=(42, 30, 24, 255))
    d.rectangle([166, 255, 256, 259], fill=(232, 192, 96, 255))
    d.text((382, 254), "别按任何键", font=font(8), fill=(120, 96, 70, 255))
    # 暗角
    vig = Image.new("RGBA", (480, 270), (0, 0, 0, 0))
    vd = ImageDraw.Draw(vig)
    vd.rectangle([0, 0, 480, 4], fill=(42, 30, 24, 35))
    vd.rectangle([0, 266, 480, 270], fill=(42, 30, 24, 35))
    vd.rectangle([0, 0, 4, 270], fill=(42, 30, 24, 35))
    vd.rectangle([476, 0, 480, 270], fill=(42, 30, 24, 35))
    im.alpha_composite(vig)
    im.convert("RGB").save(OUT / "sample_scene.png")
    im.convert("RGB").resize((960, 540), Image.Resampling.NEAREST).save(OUT / "sample_scene_2x.png")
    return im


def make_contact(tiles, sheet):
    sample = Image.open(OUT / "sample_scene_2x.png").convert("RGB")
    W = 1400
    H = 1180
    page = Image.new("RGB", (W, H), (26, 20, 16))
    d = ImageDraw.Draw(page)
    d.text((40, 28), "《放学别走》· 星露谷规格样板", font=font(32), fill=(248, 240, 224))
    d.text((40, 70), "32×32 主角四向三帧 · 16px 墙裙/水磨石/教室门", font=font(18), fill=(200, 176, 144))
    page.paste(sample, (40, 110))
    # 角色
    d.text((40, 670), "主角 32×32 · 4 向 × 3 帧", font=font(18), fill=(232, 192, 96))
    ps = sheet.resize((32 * 3 * 4, 32 * 4 * 4), Image.Resampling.NEAREST)
    page.paste(ps, (40, 700), ps)
    # 瓦片
    d.text((500, 670), "16px 瓦片 / 32×32 门", font=font(18), fill=(232, 192, 96))
    names = ["plaster", "wainscot", "terrazzo0", "terrazzo1", "terrazzo2"]
    for i, n in enumerate(names):
        tt = tiles[n].resize((96, 96), Image.Resampling.NEAREST)
        page.paste(tt, (500 + i * 100, 700), tt)
    door = tiles["door"].resize((192, 192), Image.Resampling.NEAREST)
    page.paste(door, (500, 810), door)
    win = tiles["window"].resize((192, 144), Image.Resampling.NEAREST)
    page.paste(win, (710, 810), win)
    d.text((500, 1000), "左：门 / 右：窗", font=font(16), fill=(200, 176, 144))
    d.text((40, 1120), "这是手绘样板，不是 AI 图。质感够不够，你定；不够我继续修这一组。", font=font(18), fill=(232, 192, 96))
    page.save(OUT / "contact.png")


if __name__ == "__main__":
    sheet = make_player()
    tiles = make_tiles()
    make_sample(tiles, sheet)
    make_contact(tiles, sheet)
    print("saved", OUT)


# ---------- 320×180 样板（覆盖上面的 480 版） ----------
def make_sample(tiles, sheet):
    W, H = 320, 180
    im = Image.new("RGBA", (W, H), (42, 30, 24, 255))
    d = ImageDraw.Draw(im)
    # 上墙
    for y in (18, 34):
        tile_row(im, tiles["plaster"], y, 0, W)
    tile_row(im, tiles["wainscot"], 50, 0, W)
    # 地面
    for y in range(66, 150, 16):
        for x in range(0, W, 16):
            im.paste(tiles["terrazzo" + str((x // 16 + y // 16) % 3)], (x, y))
    # 地毯
    d.rectangle([18, 100, 302, 124], fill=(138, 42, 36, 255))
    d.rectangle([20, 102, 300, 122], fill=(192, 74, 58, 255))
    d.rectangle([20, 102, 300, 103], fill=(224, 106, 74, 255))
    for x in range(24, 300, 10):
        d.rectangle([x, 104, x + 1, 120], fill=(138, 42, 36, 255))
    # 门 / 窗 / 学习园地 / 横幅
    im.paste(tiles["door"], (52, 34), tiles["door"])
    im.paste(tiles["window"], (120, 22), tiles["window"])
    d.rectangle([210, 22, 274, 54], fill=(42, 30, 24, 255))
    d.rectangle([212, 24, 272, 52], fill=(176, 122, 74, 255))
    for i in range(4):
        px, py = 216 + (i % 2) * 28, 28 + (i // 2) * 12
        d.rectangle([px, py, px + 22, py + 8], fill=(248, 240, 224, 255))
        d.rectangle([px + 2, py + 3, px + 18, py + 3], fill=(192, 74, 58, 255))
    d.rectangle([0, 18, 320, 30], fill=(192, 74, 58, 255))
    d.rectangle([0, 18, 320, 19], fill=(224, 106, 74, 255))
    for x in range(10, 320, 36):
        d.rectangle([x, 20, x + 1, 28], fill=(138, 42, 36, 255))
    d.text((160, 19), "好好学习  天天向上", font=font(8), fill=(232, 192, 96, 255), anchor="ma")
    # 钟 / 旗
    d.rectangle([190, 32, 202, 44], fill=(255, 240, 208, 255))
    d.rectangle([192, 34, 200, 42], fill=(159, 208, 208, 255))
    d.rectangle([195, 35, 196, 39], fill=(42, 30, 24, 255))
    d.polygon([(282, 24), (296, 24), (289, 36)], fill=(192, 74, 58, 255))
    # 长椅 / 绿植 / 书包 / 球 / 垃圾桶
    d.rectangle([22, 130, 62, 134], fill=(176, 122, 74, 255))
    d.rectangle([22, 134, 62, 142], fill=(138, 90, 58, 255))
    d.rectangle([26, 142, 29, 150], fill=(90, 58, 36, 255))
    d.rectangle([55, 142, 58, 150], fill=(90, 58, 36, 255))
    d.rectangle([278, 130, 292, 142], fill=(138, 90, 58, 255))
    d.rectangle([280, 122, 288, 130], fill=(74, 122, 74, 255))
    d.rectangle([274, 126, 279, 131], fill=(106, 154, 90, 255))
    d.rectangle([290, 126, 295, 131], fill=(106, 154, 90, 255))
    d.rectangle([90, 132, 106, 144], fill=(192, 74, 58, 255))
    d.rectangle([93, 129, 103, 132], fill=(138, 42, 36, 255))
    d.rectangle([170, 136, 182, 148], fill=(176, 122, 74, 255))
    d.rectangle([172, 138, 180, 146], fill=(138, 90, 58, 255))
    d.rectangle([240, 134, 252, 148], fill=(122, 138, 128, 255))
    d.rectangle([238, 132, 254, 135], fill=(176, 192, 176, 255))
    # 角色
    player = sheet.crop((0, 0, 32, 32))
    im.paste(player, (144, 118), player)
    d.ellipse([146, 148, 174, 154], fill=(42, 30, 24, 70))
    # 窗光
    light = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(light)
    ld.polygon([(120, 46), (152, 46), (230, 150), (140, 150)], fill=(255, 220, 160, 18))
    ld.rectangle([30, 66, 110, 100], fill=(255, 220, 160, 12))
    im.alpha_composite(light)
    # HUD
    d.rectangle([0, 0, W, 18], fill=(106, 74, 42, 255))
    d.rectangle([0, 0, W, 2], fill=(138, 106, 58, 255))
    d.rectangle([0, 17, W, 18], fill=(232, 192, 96, 255))
    d.text((6, 4), "08:13", font=font(10), fill=(248, 240, 224, 255))
    d.text((38, 5), "周三 早读", font=font(8), fill=(200, 176, 144, 255))
    d.text((108, 5), "目标：别出声", font=font(8), fill=(232, 192, 96, 255))
    for x, icon, val in [(196, "heart", "100"), (232, "coin", "12"), (268, "smile", "50")]:
        d.rectangle([x, 2, x + 32, 16], fill=(90, 58, 36, 255))
        d.rectangle([x + 1, 3, x + 31, 15], fill=(106, 74, 42, 255))
        d.rectangle([x + 1, 3, x + 31, 4], fill=(138, 106, 58, 255))
        if icon == "heart":
            d.rectangle([x + 5, 6, x + 6, 7], fill=(192, 74, 58, 255))
            d.rectangle([x + 8, 6, x + 9, 7], fill=(192, 74, 58, 255))
            d.rectangle([x + 4, 7, x + 10, 9], fill=(192, 74, 58, 255))
            d.rectangle([x + 5, 9, x + 9, 10], fill=(192, 74, 58, 255))
            d.rectangle([x + 6, 10, x + 8, 11], fill=(192, 74, 58, 255))
        elif icon == "coin":
            d.rectangle([x + 6, 5, x + 9, 6], fill=(232, 192, 96, 255))
            d.rectangle([x + 5, 6, x + 10, 11], fill=(232, 192, 96, 255))
            d.rectangle([x + 7, 7, x + 8, 10], fill=(176, 122, 74, 255))
        else:
            d.rectangle([x + 6, 5, x + 10, 6], fill=(232, 192, 96, 255))
            d.rectangle([x + 5, 6, x + 11, 10], fill=(232, 192, 96, 255))
            d.rectangle([x + 6, 10, x + 10, 11], fill=(232, 192, 96, 255))
            d.rectangle([x + 7, 7, x + 8, 8], fill=(42, 30, 24, 255))
            d.rectangle([x + 9, 7, x + 10, 8], fill=(42, 30, 24, 255))
        d.text((x + 12, 4), val, font=font(10), fill=(248, 240, 224, 255))
    # 对话框
    d.rectangle([0, 150, W, 180], fill=(106, 74, 42, 255))
    d.rectangle([0, 150, W, 152], fill=(90, 58, 36, 255))
    d.rectangle([0, 151, W, 152], fill=(232, 192, 96, 255))
    d.rectangle([2, 152, W - 2, 178], fill=(244, 228, 192, 255))
    d.rectangle([2, 152, W - 2, 153], fill=(216, 192, 154, 255))
    d.rectangle([5, 153, 29, 177], fill=(90, 58, 36, 255))
    d.rectangle([7, 155, 27, 175], fill=(216, 192, 154, 255))
    head = sheet.crop((10, 1, 22, 13)).resize((20, 20), Image.Resampling.NEAREST)
    im.paste(head, (7, 155), head)
    d.rectangle([32, 153, 72, 163], fill=(192, 74, 58, 255))
    d.text((34, 154), "花永奇", font=font(8), fill=(248, 240, 224, 255))
    d.text((80, 153), "走廊里没人。", font=font(10), fill=(42, 30, 24, 255))
    d.text((80, 165), "目标：别出声", font=font(8), fill=(120, 96, 70, 255))
    d.rectangle([128, 166, 250, 169], fill=(42, 30, 24, 255))
    d.rectangle([128, 166, 188, 169], fill=(232, 192, 96, 255))
    d.text((262, 165), "别按任何键", font=font(8), fill=(120, 96, 70, 255))
    # 暗角
    vig = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    vd = ImageDraw.Draw(vig)
    vd.rectangle([0, 0, W, 3], fill=(42, 30, 24, 35))
    vd.rectangle([0, H - 3, W, H], fill=(42, 30, 24, 35))
    vd.rectangle([0, 0, 3, H], fill=(42, 30, 24, 35))
    vd.rectangle([W - 3, 0, W, H], fill=(42, 30, 24, 35))
    im.alpha_composite(vig)
    im.convert("RGB").save(OUT / "sample_scene.png")
    im.convert("RGB").resize((960, 540), Image.Resampling.NEAREST).save(OUT / "sample_scene_2x.png")
    return im


def make_contact(tiles, sheet):
    sample = Image.open(OUT / "sample_scene_2x.png").convert("RGB")
    page = Image.new("RGB", (1400, 1160), (26, 20, 16))
    d = ImageDraw.Draw(page)
    d.text((40, 26), "《放学别走》· 星露谷规格样板", font=font(32), fill=(248, 240, 224))
    d.text((40, 68), "320×180 · 16px 瓦片 · 32×32 主角四向三帧", font=font(18), fill=(200, 176, 144))
    page.paste(sample, (40, 104))
    d.text((40, 664), "主角 32×32 · 4 向 × 3 帧", font=font(18), fill=(232, 192, 96))
    ps = sheet.resize((32 * 3 * 3, 32 * 4 * 3), Image.Resampling.NEAREST)
    page.paste(ps, (40, 694), ps)
    d.text((400, 664), "16px 瓦片 / 32×32 门", font=font(18), fill=(232, 192, 96))
    names = ["plaster", "wainscot", "terrazzo0", "terrazzo1", "terrazzo2"]
    for i, n in enumerate(names):
        tt = tiles[n].resize((80, 80), Image.Resampling.NEAREST)
        page.paste(tt, (400 + i * 86, 694), tt)
    door = tiles["door"].resize((160, 160), Image.Resampling.NEAREST)
    page.paste(door, (400, 790), door)
    win = tiles["window"].resize((160, 120), Image.Resampling.NEAREST)
    page.paste(win, (580, 790), win)
    d.text((400, 960), "左：门 / 右：窗", font=font(16), fill=(200, 176, 144))
    d.text((40, 1112), "手绘样板，不是 AI 图。质感够不够你定；不够我继续修这一组。", font=font(18), fill=(232, 192, 96))
    page.save(OUT / "contact.png")
