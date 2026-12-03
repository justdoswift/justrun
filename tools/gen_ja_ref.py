#!/usr/bin/env python3
"""Z-Image Omni 参考图条件：用一张正面图生成同一角色的侧面/走路帧。

用法:
    python3 tools/gen_ja_ref.py side
    python3 tools/gen_ja_ref.py walk
"""

import json
import shutil
import subprocess
import time
import urllib.parse
import urllib.request
from pathlib import Path

API = "http://127.0.0.1:8188"
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs/design/ja"
OUT.mkdir(parents=True, exist_ok=True)
JA = Path("/Users/gepeng/Documents/coolweb/justanimate")
BIN = JA / "target/release/ja-pixel"
INPUT_DIRS = [
    Path("/Users/gepeng/ComfyUI-Shared/input"),
    Path("/Users/gepeng/ComfyUI-Installs/ComfyUI/ComfyUI/input"),
]

UNET = "z_image_turbo_bf16.safetensors"
CLIP = "qwen_3_4b.safetensors"
VAE = "ae.safetensors"
LORA = "pixel_art_style_z_image_turbo.safetensors"

PRESETS = {
    "side": (
        "the same character as the reference image, a 14-year-old Chinese schoolboy in a blue and white "
        "school tracksuit with a red backpack, full body side view facing right, standing, same face, "
        "same hair, same outfit and colors, 16-color pixel art, thick dark outline, flat colors, "
        "no anti-aliasing, Stardew Valley style, clean silhouette, plain solid white background"
    ),
    "walk": (
        "the same character as the reference image, a 14-year-old Chinese schoolboy in a blue and white "
        "school tracksuit with a red backpack, full body side view facing right, one leg forward mid-step, "
        "walking pose, same face, same hair, same outfit and colors, 16-color pixel art, thick dark outline, "
        "flat colors, no anti-aliasing, Stardew Valley style, clean silhouette, plain solid white background"
    ),
    "back": (
        "the same character as the reference image, a 14-year-old Chinese schoolboy in a blue and white "
        "school tracksuit with a red backpack, full body back view, standing, seen from behind, same hair, "
        "same outfit and colors, 16-color pixel art, thick dark outline, flat colors, no anti-aliasing, "
        "Stardew Valley style, clean silhouette, plain solid white background"
    ),
}


def workflow(prompt: str, seed: int, ref_name: str, size: int = 1024) -> dict:
    return {
        "11": {"class_type": "UNETLoader", "inputs": {"unet_name": UNET, "weight_dtype": "default"}},
        "12": {"class_type": "CLIPLoader", "inputs": {"clip_name": CLIP, "type": "lumina2", "device": "default"}},
        "13": {"class_type": "VAELoader", "inputs": {"vae_name": VAE}},
        "14": {"class_type": "ModelSamplingAuraFlow", "inputs": {"model": ["11", 0], "shift": 3.0}},
        "15": {"class_type": "LoraLoaderModelOnly", "inputs": {"model": ["14", 0], "lora_name": LORA, "strength_model": 1.0}},
        "20": {"class_type": "LoadImage", "inputs": {"image": ref_name}},
        "6": {
            "class_type": "TextEncodeZImageOmni",
            "inputs": {
                "clip": ["12", 0],
                "prompt": prompt,
                "auto_resize_images": True,
                "vae": ["13", 0],
                "image1": ["20", 0],
            },
        },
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
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": "justrun_ref"}},
    }


def post(path: str, data: dict) -> dict:
    req = urllib.request.Request(API + path, data=json.dumps(data).encode(), headers={"Content-Type": "application/json"})
    return json.loads(urllib.request.urlopen(req, timeout=30).read())


def get(path: str) -> dict:
    return json.loads(urllib.request.urlopen(API + path, timeout=30).read())


def run(preset: str, ref_name: str, seed: int = 20051109) -> Path:
    pid = post("/prompt", {"prompt": workflow(PRESETS[preset], seed, ref_name)})["prompt_id"]
    print(f"[{preset}] {pid} ref={ref_name} seed={seed}", flush=True)
    for _ in range(1800):
        time.sleep(2)
        history = get(f"/history/{pid}")
        if pid not in history:
            continue
        for node in history[pid]["outputs"].values():
            for img in node.get("images", []):
                q = urllib.parse.urlencode({"filename": img["filename"], "subfolder": img.get("subfolder", ""), "type": img["type"]})
                data = urllib.request.urlopen(f"{API}/view?{q}", timeout=30).read()
                raw = OUT / f"{preset}_ref_raw.png"
                raw.write_bytes(data)
                print("raw", raw, flush=True)
                subprocess.run([str(BIN), str(raw), "--sizes", "128,64"], check=True)
                for size in ("128", "64"):
                    src = OUT / f"{preset}_ref_raw_{size}.png"
                    dst = OUT / f"{preset}_ref_{size}.png"
                    if src.exists():
                        src.replace(dst)
                return raw
    raise SystemExit("timeout")


def main() -> None:
    ref = "boy_front.png"
    src = OUT / "boy_front_raw.png"
    for d in INPUT_DIRS:
        if d.exists():
            shutil.copyfile(src, d / ref)
            print("copied ref to", d / ref)
    run("side", ref)
    run("walk", ref)
    run("back", ref)


if __name__ == "__main__":
    main()
