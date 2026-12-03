#!/usr/bin/env python3
"""街区角色素材：妈妈 / 黄毛 / 网管。

沿用 gen_ja_assets.py 的 ComfyUI 工作流（Z-Image-Turbo + pixel LoRA），走 ja-pixel 后处理。
输出：docs/design/ja/*_raw.png 与 assets/sprites/*_32.png

    python3 tools/gen_street_assets.py mom hood net_owner
    python3 tools/gen_street_assets.py            # 全部
"""

import shutil
import sys
from pathlib import Path

from gen_ja_assets import OUT, ROOT, generate

SPRITES = ROOT / "assets/sprites"

PRESETS = {
    "mom": (
        "a 38-year-old Chinese mother in the year 2005, floral apron over a knit cardigan, "
        "short permed hair, holding a plastic grocery bag, stern face, full body, front view, "
        "big head, thick dark outline, clean silhouette, plain solid white background",
        "128,64,32",
    ),
    "hood": (
        "a 17-year-old Chinese street punk with bleached yellow hair, a loud short-sleeve "
        "hawaiian shirt, baggy jeans and plastic slippers, hands in pockets, cocky grin, "
        "full body, front view, big head, thick dark outline, clean silhouette, "
        "plain solid white background",
        "128,64,32",
    ),
    "net_owner": (
        "a chubby 30-year-old Chinese internet cafe owner with a buzz cut, white tank top, "
        "a cigarette, arms crossed, full body, front view, big head, thick dark outline, "
        "clean silhouette, plain solid white background",
        "128,64,32",
    ),
}


def main() -> None:
    SPRITES.mkdir(parents=True, exist_ok=True)
    names = sys.argv[1:] or list(PRESETS)
    for name in names:
        if name not in PRESETS:
            raise SystemExit(f"unknown preset: {name}")
        if (OUT / f"{name}_32.png").exists():
            print(f"[{name}] exists, skip", flush=True)
        else:
            generate(name, *PRESETS[name])
        for size in ("32", "64"):
            src = OUT / f"{name}_{size}.png"
            if src.exists():
                shutil.copyfile(src, SPRITES / f"{name}_{size}.png")
                print("sprite", SPRITES / f"{name}_{size}.png", flush=True)


if __name__ == "__main__":
    main()
