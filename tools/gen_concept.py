#!/usr/bin/env python3
"""本地 ComfyUI 出风格概念图：同一段走廊，四种画风。

用法:
    python3 tools/gen_concept.py nostalgic
    python3 tools/gen_concept.py all

依赖 justanimate 的 Z-Image 工作流和 pixel-art LoRA；ComfyUI 需在 8188。
"""

import argparse
import json
import time
import urllib.parse
import urllib.request
import uuid
from pathlib import Path

from PIL import Image, ImageEnhance

API = "http://127.0.0.1:8188"
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs/concepts"
OUT.mkdir(parents=True, exist_ok=True)

UNET = "z_image_turbo_bf16.safetensors"
CLIP = "qwen_3_4b.safetensors"
VAE = "ae.safetensors"
LORA = "pixel_art_style_z_image_turbo.safetensors"

SCENE = (
    "A wide 16:9 game scene of a 2005 Chinese county middle school first-floor hallway, "
    "top-down three-quarter view. On the left a green iron school gate with a small guard booth; "
    "in the center a long corridor with terrazzo floor, cream walls with dark green wainscoting, "
    "three wooden classroom doors with frosted glass windows, a red banner and a cork notice board; "
    "on the right an open doorway into a tiled boys' toilet with three green stall doors and ceramic sinks. "
    "A 14-year-old boy in a blue and white school tracksuit with a red backpack sneaks toward the toilet; "
    "a middle-aged female teacher with glasses and a gray cardigan walks toward him holding a notebook. "
)

STYLES = {
    "nostalgic": {
        "lora": True,
        "prompt": (
            "Pixel art style. " + SCENE +
            "Muted nostalgic palette: desaturated teal-green, cream, worn wood, warm tungsten "
            "fluorescent light, cool blue shadows, fine ordered dithering, dust motes, long soft "
            "shadows, terrazzo speckles and ceramic tile details. Quiet, slightly melancholy, like a "
            "half-remembered morning. Crisp square pixels, no text, no UI, no watermark."
        ),
        "colors": 28,
    },
    "manga": {
        "lora": False,
        "prompt": (
            "A 1990s Hong Kong delinquent manga illustration, wide 16:9 shot. " + SCENE +
            "Bold black ink outlines, dramatic perspective, saturated jade green and blood red, harsh "
            "fluorescent tubes, gritty textured walls, exaggerated cast shadows, smoky air, tense and "
            "energetic, cinematic. No text, no UI, no watermark."
        ),
        "colors": 18,
        "contrast": 1.12,
    },
    "gameboy": {
        "lora": True,
        "prompt": (
            "Pixel art style. " + SCENE +
            "Strong readable silhouettes, minimal detail, moody handheld-game composition, clear "
            "shapes, high contrast, no text, no UI, no watermark."
        ),
        "gameboy": True,
    },
    "warm": {
        "lora": False,
        "prompt": (
            "Warm hand-painted illustration, wide 16:9 shot. " + SCENE +
            "Late-afternoon golden sunlight through the windows, dusty orange and faded blue palette, "
            "long soft shadows, worn walls and tiles, coming-of-age nostalgia, 2000s summer evening, "
            "detailed and warm, painterly. No text, no UI, no watermark."
        ),
        "colors": 40,
    },
}


def workflow(prompt: str, seed: int, width: int, height: int, lora: bool) -> dict:
    wf = {
        "11": {"class_type": "UNETLoader", "inputs": {"unet_name": UNET, "weight_dtype": "default"}},
        "12": {"class_type": "CLIPLoader", "inputs": {"clip_name": CLIP, "type": "lumina2", "device": "default"}},
        "13": {"class_type": "VAELoader", "inputs": {"vae_name": VAE}},
        "14": {"class_type": "ModelSamplingAuraFlow", "inputs": {"model": ["11", 0], "shift": 3.0}},
        "6": {"class_type": "TextEncodeZImageOmni", "inputs": {"clip": ["12", 0], "prompt": prompt, "auto_resize_images": True}},
        "7": {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["6", 0]}},
        "5": {"class_type": "EmptySD3LatentImage", "inputs": {"width": width, "height": height, "batch_size": 1}},
        "8": {"class_type": "VAEDecode", "inputs": {"samples": ["3", 0], "vae": ["13", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": "justrun_concept"}},
    }
    model = ["14", 0]
    if lora:
        wf["15"] = {"class_type": "LoraLoaderModelOnly", "inputs": {"model": ["14", 0], "lora_name": LORA, "strength_model": 0.9}}
        model = ["15", 0]
    wf["3"] = {
        "class_type": "KSampler",
        "inputs": {
            "model": model,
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
    }
    return wf


def post(path: str, data: dict) -> dict:
    req = urllib.request.Request(
        API + path,
        data=json.dumps(data).encode(),
        headers={"Content-Type": "application/json"},
    )
    return json.loads(urllib.request.urlopen(req, timeout=30).read())


def get(path: str) -> dict:
    return json.loads(urllib.request.urlopen(API + path, timeout=30).read())


def generate(style: str, seed: int, width: int, height: int) -> Path:
    cfg = STYLES[style]
    pid = post("/prompt", {"prompt": workflow(cfg["prompt"], seed, width, height, cfg["lora"])})["prompt_id"]
    print(f"[{style}] prompt_id={pid} seed={seed}", flush=True)
    for _ in range(1800):
        time.sleep(2)
        history = get(f"/history/{pid}")
        if pid not in history:
            continue
        for node in history[pid]["outputs"].values():
            for img in node.get("images", []):
                q = urllib.parse.urlencode({"filename": img["filename"], "subfolder": img.get("subfolder", ""), "type": img["type"]})
                data = urllib.request.urlopen(f"{API}/view?{q}", timeout=30).read()
                raw = OUT / f"{style}_raw.png"
                raw.write_bytes(data)
                return raw
    raise SystemExit(f"{style} timeout")


def pixelize(raw: Path, style: str) -> Path:
    cfg = STYLES[style]
    im = Image.open(raw).convert("RGB")
    im = im.resize((640, 360), Image.Resampling.BOX)
    if cfg.get("gameboy"):
        # 4 色 Game Boy 绿
        gray = im.convert("L")
        out = Image.new("RGB", im.size)
        palette = [(15, 56, 15), (48, 98, 48), (139, 172, 15), (155, 188, 15)]
        px = out.load()
        src = gray.load()
        for y in range(im.height):
            for x in range(im.width):
                v = src[x, y]
                px[x, y] = palette[0] if v < 55 else palette[1] if v < 120 else palette[2] if v < 190 else palette[3]
    else:
        if cfg.get("contrast"):
            im = ImageEnhance.Contrast(im).enhance(cfg["contrast"])
        out = im.quantize(colors=cfg.get("colors", 32), method=Image.MEDIANCUT, dither=Image.FLOYDSTEINBERG).convert("RGB")
    out = out.resize((1280, 720), Image.Resampling.NEAREST)
    dst = OUT / f"{style}.png"
    out.save(dst)
    return dst


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("style", choices=list(STYLES) + ["all"])
    ap.add_argument("--seed", type=int, default=None)
    ap.add_argument("--width", type=int, default=1024)
    ap.add_argument("--height", type=int, default=576)
    args = ap.parse_args()
    styles = list(STYLES) if args.style == "all" else [args.style]
    for i, style in enumerate(styles):
        seed = args.seed if args.seed is not None else int(uuid.uuid4().int % (2**32))
        raw = generate(style, seed, args.width, args.height)
        print("raw", raw, flush=True)
        dst = pixelize(raw, style)
        print("saved", dst, flush=True)


if __name__ == "__main__":
    main()
