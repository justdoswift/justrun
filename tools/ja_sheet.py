#!/usr/bin/env python3
"""用 svntax 的 4-walk sprite sheet LoRA 跑一张主角 sheet。

输入一张角色图（默认 docs/design/ja/boy_front_raw.png），输出 512×512 的 4×4 sheet：
四行分别是 下/左/右/上，每行 3 帧走路 + 1 个动作帧。

用法：
    python3 tools/ja_sheet.py
    JA_REF=path/to/char.png python3 tools/ja_sheet.py
"""

import json
import os
import shutil
import time
import urllib.parse
import urllib.request
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs/design/ja-sheet"
REF = Path(os.environ.get("JA_REF", ROOT / "docs/design/ja/boy_front_raw.png"))
API = "http://127.0.0.1:8188"
INPUT_DIRS = [
    Path("/Users/gepeng/ComfyUI-Shared/input"),
    Path("/Users/gepeng/ComfyUI-Installs/ComfyUI/ComfyUI/input"),
]

UNET = "flux-2-klein-base-4b-fp16.safetensors"
VAE = "flux2-vae.safetensors"
CLIP = "qwen_3_4b.safetensors"
LORA = "pixel_4walk_small_flux2_klein_base_4b_v1.safetensors"

PROMPT = (
    "Create a pixel art spritesheet of the character in the image. "
    "The spritesheet is a 4 by 4 grid of four rows of frames - "
    "first row is 3 walking frames facing down and 1 frame both arms raised, "
    "second row is 3 walking frames facing left and 1 frame jumping left, "
    "third row is 3 walking frames facing right and 1 frame jumping right, "
    "fourth row is 3 walking frames back view facing up and 1 frame lying on floor."
)

SEED = int(os.environ.get("JA_SEED", "20051109"))
STEPS = int(os.environ.get("JA_STEPS", "20"))


def workflow(ref_name: str, seed: int) -> dict:
    return {
        "70": {"class_type": "UNETLoader", "inputs": {"unet_name": UNET, "weight_dtype": "default"}},
        "71": {"class_type": "CLIPLoader", "inputs": {"clip_name": CLIP, "type": "flux2", "device": "default"}},
        "72": {"class_type": "VAELoader", "inputs": {"vae_name": VAE}},
        "100": {"class_type": "LoraLoaderModelOnly", "inputs": {"model": ["70", 0], "lora_name": LORA, "strength_model": 1.0}},
        "76": {"class_type": "LoadImage", "inputs": {"image": ref_name}},
        "80": {"class_type": "ImageScaleToTotalPixels", "inputs": {"image": ["76", 0], "upscale_method": "nearest-exact", "megapixels": 1.0, "resolution_steps": 1}},
        "78": {"class_type": "VAEEncode", "inputs": {"pixels": ["80", 0], "vae": ["72", 0]}},
        "74": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["71", 0], "text": PROMPT}},
        "67": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["71", 0], "text": ""}},
        "77": {"class_type": "ReferenceLatent", "inputs": {"conditioning": ["74", 0], "latent": ["78", 0]}},
        "76b": {"class_type": "ReferenceLatent", "inputs": {"conditioning": ["67", 0], "latent": ["78", 0]}},
        "63": {"class_type": "CFGGuider", "inputs": {"model": ["100", 0], "positive": ["77", 0], "negative": ["76b", 0], "cfg": 5.0}},
        "73": {"class_type": "RandomNoise", "inputs": {"noise_seed": seed}},
        "61": {"class_type": "KSamplerSelect", "inputs": {"sampler_name": "euler"}},
        "62": {"class_type": "Flux2Scheduler", "inputs": {"steps": STEPS, "width": 512, "height": 512}},
        "66": {"class_type": "EmptyFlux2LatentImage", "inputs": {"width": 512, "height": 512, "batch_size": 1}},
        "64": {"class_type": "SamplerCustomAdvanced", "inputs": {"noise": ["73", 0], "guider": ["63", 0], "sampler": ["61", 0], "sigmas": ["62", 0], "latent_image": ["66", 0]}},
        "65": {"class_type": "VAEDecode", "inputs": {"samples": ["64", 0], "vae": ["72", 0]}},
        "9": {"class_type": "SaveImage", "inputs": {"images": ["65", 0], "filename_prefix": "justrun_sheet"}},
    }


def post(path: str, data: dict) -> dict:
    req = urllib.request.Request(API + path, data=json.dumps(data).encode(), headers={"Content-Type": "application/json"})
    return json.loads(urllib.request.urlopen(req, timeout=30).read())


def get(path: str) -> dict:
    return json.loads(urllib.request.urlopen(API + path, timeout=30).read())


def generate(ref_name: str) -> Path:
    OUT.mkdir(parents=True, exist_ok=True)
    pid = post("/prompt", {"prompt": workflow(ref_name, SEED)})["prompt_id"]
    print(f"sheet {pid} seed={SEED} steps={STEPS}", flush=True)
    for _ in range(3600):
        time.sleep(3)
        history = get(f"/history/{pid}")
        if pid not in history:
            continue
        entry = history[pid]
        status = entry.get("status", {})
        if status.get("status_str") == "error":
            raise SystemExit(f"ComfyUI error: {status.get('messages')}")
        for node in entry["outputs"].values():
            for img in node.get("images", []):
                q = urllib.parse.urlencode({"filename": img["filename"], "subfolder": img.get("subfolder", ""), "type": img["type"]})
                data = urllib.request.urlopen(f"{API}/view?{q}", timeout=120).read()
                path = OUT / "player_sheet_512.png"
                path.write_bytes(data)
                print("raw", path, flush=True)
                return path
    raise SystemExit("timeout")


def upscale(path: Path, factor: int = 2) -> Image.Image:
    im = Image.open(path).convert("RGB")
    return im.resize((im.width * factor, im.height * factor), Image.Resampling.NEAREST)


def main() -> None:
    if not REF.is_file():
        raise SystemExit(f"参考图不存在：{REF}")
    for d in INPUT_DIRS:
        if d.is_dir():
            shutil.copyfile(REF, d / "edit_char_01.png")
            print("ref ->", d / "edit_char_01.png", flush=True)
    sheet = generate("edit_char_01.png")
    im = Image.open(sheet)
    print("sheet size", im.size, flush=True)
    upscale(sheet, 2).save(OUT / "player_sheet_1024.png")


if __name__ == "__main__":
    main()
