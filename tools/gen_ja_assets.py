#!/usr/bin/env python3
"""用 justanimate 的 ComfyUI 工作流出角色/道具，再走 ja-pixel 后处理。

用法:
    python3 tools/gen_ja_assets.py
"""

import json
import subprocess
import time
import urllib.parse
import urllib.request
import uuid
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

API = "http://127.0.0.1:8188"
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs/design/ja"
OUT.mkdir(parents=True, exist_ok=True)
JA = Path("/Users/gepeng/Documents/coolweb/justanimate")
BIN = JA / "target/release/ja-pixel"

UNET = "z_image_turbo_bf16.safetensors"
CLIP = "qwen_3_4b.safetensors"
VAE = "ae.safetensors"
LORA = "pixel_art_style_z_image_turbo.safetensors"

STYLE = (
    "pixel art game sprite, {subject}, one single object, isolated, full object in frame, "
    "simple flat shapes, minimal detail, thick dark outline, plain solid white background, "
    "2005 Chinese school, muted palette"
)

PRESETS = {
    "teacher": (
        "a middle-aged Chinese female teacher with glasses, a gray cardigan, a dark skirt and a red notebook, "
        "full body, front view, big head, thick dark outline, clean silhouette",
        "128,64",
    ),
    "boy_side": (
        "the same 14-year-old Chinese schoolboy in a blue and white school tracksuit with a red backpack, "
        "full body, side view facing right, big head, thick dark outline, clean silhouette",
        "128,64",
    ),
    "gate": (
        "a green iron Chinese school gate with a small guard booth, front view, game prop, thick dark outline",
        "128,64",
    ),
    "bench": (
        "a wooden school corridor bench, front view, game prop, thick dark outline",
        "64,32",
    ),
    "dispenser": (
        "a white water dispenser with a blue water bottle, front view, game prop, thick dark outline",
        "64,32",
    ),
}


def workflow(prompt: str, seed: int, size: int = 1024) -> dict:
    return {
        "11": {"class_type": "UNETLoader", "inputs": {"unet_name": UNET, "weight_dtype": "default"}},
        "12": {"class_type": "CLIPLoader", "inputs": {"clip_name": CLIP, "type": "lumina2", "device": "default"}},
        "13": {"class_type": "VAELoader", "inputs": {"vae_name": VAE}},
        "14": {"class_type": "ModelSamplingAuraFlow", "inputs": {"model": ["11", 0], "shift": 3.0}},
        "15": {"class_type": "LoraLoaderModelOnly", "inputs": {"model": ["14", 0], "lora_name": LORA, "strength_model": 1.0}},
        "6": {"class_type": "TextEncodeZImageOmni", "inputs": {"clip": ["12", 0], "prompt": prompt, "auto_resize_images": True}},
        "7": {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["6", 0]}},
        "5": {"class_type": "EmptySD3LatentImage", "inputs": {"width": size, "height": size, "batch_size": 1}},
        "3": {
            "class_type": "KSampler",
            "inputs": {
                "model": ["15", 0],
                "positive": ["6", 0],
                "negative": ["7", 0],
                "latent_image": ["5", 0],
                "seed": seed,
                "steps": 8,
                "cfg": 1.0,
                "sampler_name": "res_multistep",
                "scheduler": "simple",
                "denoise": 1.0,
            },
        },
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["3", 0], "vae": ["13", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": "justrun_ja"}},
    }


def post(path: str, data: dict) -> dict:
    req = urllib.request.Request(API + path, data=json.dumps(data).encode(), headers={"Content-Type": "application/json"})
    return json.loads(urllib.request.urlopen(req, timeout=30).read())


def get(path: str) -> dict:
    return json.loads(urllib.request.urlopen(API + path, timeout=30).read())


def generate(name: str, subject: str, sizes: str, seed: int | None = None) -> Path:
    prompt = STYLE.format(subject=subject)
    if seed is None:
        seed = int(uuid.uuid4().int % (2**32))
    pid = post("/prompt", {"prompt": workflow(prompt, seed)})["prompt_id"]
    print(f"[{name}] {pid}", flush=True)
    for _ in range(1800):
        time.sleep(2)
        history = get(f"/history/{pid}")
        if pid not in history:
            continue
        for node in history[pid]["outputs"].values():
            for img in node.get("images", []):
                q = urllib.parse.urlencode({"filename": img["filename"], "subfolder": img.get("subfolder", ""), "type": img["type"]})
                data = urllib.request.urlopen(f"{API}/view?{q}", timeout=30).read()
                raw = OUT / f"{name}_raw.png"
                raw.write_bytes(data)
                print("raw", raw, flush=True)
                subprocess.run([str(BIN), str(raw), "--sizes", sizes], check=True)
                for size in sizes.split(","):
                    src = OUT / f"{name}_raw_{size}.png"
                    dst = OUT / f"{name}_{size}.png"
                    if src.exists():
                        src.replace(dst)
                return raw
    raise SystemExit(f"{name} timeout")


def preview():
    names = [
        ("boy_front", "主角正面", "128,64,32"),
        ("teacher", "李老师", "128,64"),
        ("boy_side", "主角侧面", "128,64"),
        ("gate", "校门", "128,64"),
        ("bench", "长椅", "64,32"),
        ("dispenser", "饮水机", "64,32"),
    ]
    font = ImageFont.truetype(str(ROOT / "assets/fonts/ark12.ttf"), 22)
    title = ImageFont.truetype(str(ROOT / "assets/fonts/ark12.ttf"), 32)
    cell_w, cell_h = 300, 300
    cols = 3
    rows = 2
    sheet = Image.new("RGB", (cols * cell_w + 40, rows * (cell_h + 40) + 100), (26, 22, 18))
    d = ImageDraw.Draw(sheet)
    d.text((20, 18), "justanimate · 主角 / 老师 / 道具", font=title, fill=(244, 228, 192))
    for i, (name, label, sizes) in enumerate(names):
        c, r = i % cols, i // cols
        x = 20 + c * cell_w
        y = 80 + r * (cell_h + 40)
        d.text((x, y), label, font=font, fill=(232, 192, 96))
        # 棋盘底
        for yy in range(0, cell_h, 20):
            for xx in range(0, cell_w, 20):
                col = (38, 33, 28) if (xx // 20 + yy // 20) % 2 else (30, 26, 22)
                d.rectangle([x + xx, y + 30 + yy, x + xx + 19, y + 30 + yy + 19], fill=col)
        # 选最大可用尺寸
        p = OUT / f"{name}_{sizes.split(',')[0]}.png"
        if not p.exists():
            p = OUT / f"{name}_{sizes.split(',')[-1]}.png"
        if p.exists():
            im = Image.open(p).convert("RGBA")
            scale = min(260 / im.width, 250 / im.height)
            im = im.resize((int(im.width * scale), int(im.height * scale)), Image.Resampling.NEAREST)
            sheet.paste(im, (x + (cell_w - im.width) // 2, y + 30 + (cell_h - im.height) // 2), im)
    sheet.save(OUT / "contact.png")
    print("contact", OUT / "contact.png")


def main():
    for name, (subject, sizes) in PRESETS.items():
        if (OUT / f"{name}_raw.png").exists():
            continue
        generate(name, subject, sizes)
    preview()


if __name__ == "__main__":
    main()
