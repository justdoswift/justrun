#!/usr/bin/env python3
"""主角 anchor pilot：正面锚图 -> 侧面/背面候选 -> ja-pixel 64 -> 对比图。

只跑 headless：ComfyUI HTTP + ja-pixel CLI，不开任何窗口。
用法：python3 tools/ja_pilot.py
"""

import json
import os
import shutil
import subprocess
import time
import urllib.parse
import urllib.request
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs/design/ja-pilot"
RAW = OUT / "raw"
ANCHOR = ROOT / "docs/design/ja/boy_front_raw.png"
FRONT_64 = ROOT / "docs/design/ja/boy_front_64.png"
CURRENT_32 = ROOT / "assets/sprites/player_32.png"
JA = Path("/Users/gepeng/Documents/coolweb/justanimate")
PIXEL = JA / "target/release/ja-pixel"
API = "http://127.0.0.1:8188"
INPUT_DIRS = [
    Path("/Users/gepeng/ComfyUI-Shared/input"),
    Path("/Users/gepeng/ComfyUI-Installs/ComfyUI/ComfyUI/input"),
]

UNET = "z_image_turbo_bf16.safetensors"
CLIP = "qwen_3_4b.safetensors"
VAE = "ae.safetensors"
LORA = "pixel_art_style_z_image_turbo.safetensors"

BASE = (
    "the same character as the reference image, a 14-year-old Chinese schoolboy "
    "in a blue and white school tracksuit with a red backpack, {view}, standing, "
    "same face, same hair, same outfit and colors, same proportions, "
    "16-color pixel art, thick dark outline, flat colors, no anti-aliasing, "
    "Stardew Valley style, clean silhouette, plain solid white background"
)

SIZE = int(os.environ.get("JA_PILOT_SIZE", "1024"))

PRESETS = {
    "side": BASE.format(view="full body side view facing right"),
    "back": BASE.format(view="full body back view, seen from behind"),
    "walk": BASE.format(view="full body side view facing right, one leg forward mid-step, walking pose"),
}


def workflow(prompt: str, seed: int, ref_name: str, batch: int = 1, size: int = SIZE) -> dict:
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
        "5": {"class_type": "EmptySD3LatentImage", "inputs": {"width": size, "height": size, "batch_size": batch}},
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
        "9": {"class_type": "SaveImage", "inputs": {"images": ["8", 0], "filename_prefix": "justrun_pilot"}},
    }


def post(path: str, data: dict) -> dict:
    req = urllib.request.Request(
        API + path,
        data=json.dumps(data).encode(),
        headers={"Content-Type": "application/json"},
    )
    return json.loads(urllib.request.urlopen(req, timeout=30).read())


def get(path: str) -> dict:
    return json.loads(urllib.request.urlopen(API + path, timeout=30).read())


def run(preset: str, prompt: str, seed: int, index: int, batch: int = 1) -> list[Path]:
    RAW.mkdir(parents=True, exist_ok=True)
    pid = post("/prompt", {"prompt": workflow(prompt, seed, "boy_front.png", batch, SIZE)})["prompt_id"]
    print(f"[{preset}#{index}] {pid} seed={seed} batch={batch}", flush=True)
    for _ in range(1800):
        time.sleep(2)
        history = get(f"/history/{pid}")
        if pid not in history:
            continue
        entry = history[pid]
        status = entry.get("status", {})
        if status.get("status_str") == "error":
            raise SystemExit(f"{preset} ComfyUI error: {status.get('messages')}")
        paths: list[Path] = []
        for node in entry["outputs"].values():
            for img in node.get("images", []):
                q = urllib.parse.urlencode(
                    {"filename": img["filename"], "subfolder": img.get("subfolder", ""), "type": img["type"]}
                )
                data = urllib.request.urlopen(f"{API}/view?{q}", timeout=60).read()
                path = RAW / f"{preset}_{index}_raw.png"
                path.write_bytes(data)
                paths.append(path)
        if paths:
            print(f"[{preset}#{index}] downloaded {len(paths)}", flush=True)
            return paths
    raise SystemExit(f"{preset} timeout")


def pixelize(raw: Path, preset: str, index: int) -> Path:
    subprocess.run([str(PIXEL), str(raw), "--sizes", "64"], check=True, stdout=subprocess.DEVNULL)
    src = raw.with_name(raw.stem + "_64.png")
    if not src.exists():
        raise SystemExit(f"ja-pixel 没有产出 {src}")
    dst = OUT / f"player_{preset}_{index}_64.png"
    shutil.copyfile(src, dst)
    return dst


def stats(path: Path) -> dict:
    im = Image.open(path).convert("RGBA")
    alpha = im.getchannel("A")
    bbox = alpha.getbbox()
    h = bbox[3] - bbox[1] if bbox else 0
    w = bbox[2] - bbox[0] if bbox else 0
    opaque = [p for p in im.getdata() if p[3] > 0]
    colors = len(set(opaque))
    cover = len(opaque) / (im.width * im.height)
    score = min(h, 64) / 64.0
    if cover < 0.08 or cover > 0.55:
        score -= 0.35
    if colors > 32:
        score -= 0.1
    if w > 62:
        score -= 0.1
    return {"score": round(score, 3), "h": h, "w": w, "colors": colors, "cover": round(cover, 3)}


def up(path: Path, factor: int) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    return im.resize((im.width * factor, im.height * factor), Image.Resampling.NEAREST)


def sheet(front: Path, side_best: Path, back_best: Path, side_all: list[Path], back_all: list[Path]) -> None:
    font_path = ROOT / "assets/fonts/ark12.ttf"
    title_f = ImageFont.truetype(str(font_path), 26)
    label_f = ImageFont.truetype(str(font_path), 16)
    cell = 256
    gap = 18
    W = cell * 4 + gap * 5
    H = 120 + (cell + 54) * 3
    img = Image.new("RGB", (W, H), "#15181f")
    d = ImageDraw.Draw(img)
    d.text((gap, 18), "主角 pilot · anchor 三视图", font=title_f, fill="#f0d9a8")
    d.text((gap, 56), "锚图 + 侧/背各 3 候选，ja-pixel 64px；最后一格是当前 32px", font=label_f, fill="#9aa09a")

    def put(x: int, y: int, path: Path, label: str, factor: int = 4) -> None:
        d.text((x, y), label, font=label_f, fill="#f0d9a8")
        img.paste(up(path, factor), (x, y + 24), up(path, factor))

    y = 96
    put(gap, y, front, "锚图 front 64")
    put(gap * 2 + cell, y, side_best, "side 最佳")
    put(gap * 3 + cell * 2, y, back_best, "back 最佳")
    put(gap * 4 + cell * 3, y, CURRENT_32, "当前 32px", factor=8)

    y += cell + 54
    for i, path in enumerate(side_all):
        put(gap + i * (cell + gap), y, path, f"side 候选 {i}")
    y += cell + 54
    for i, path in enumerate(back_all):
        put(gap + i * (cell + gap), y, path, f"back 候选 {i}")

    img.save(OUT / "contact.png")
    print("contact", OUT / "contact.png", flush=True)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for d in INPUT_DIRS:
        if d.is_dir():
            shutil.copyfile(ANCHOR, d / "boy_front.png")
            print("anchor ->", d / "boy_front.png", flush=True)

    manifest = {"anchor": str(ANCHOR), "views": {}}
    seeds = [20051109, 20051110]
    for preset in ("side", "back"):
        raw_paths: list[Path] = []
        for i, seed in enumerate(seeds):
            raw_paths += run(preset, PRESETS[preset], seed=seed, index=i)
        processed = [pixelize(raw, preset, i) for i, raw in enumerate(raw_paths)]
        rows = []
        for path in processed:
            s = stats(path)
            rows.append({"path": str(path), **s})
            print(f"  {path.name}: {s}", flush=True)
        best = max(rows, key=lambda r: r["score"])
        manifest["views"][preset] = {"candidates": rows, "best": best["path"]}
        print(f"[{preset}] best {best['path']} {best['score']}", flush=True)

    side_all = [Path(r["path"]) for r in manifest["views"]["side"]["candidates"]]
    back_all = [Path(r["path"]) for r in manifest["views"]["back"]["candidates"]]
    side_best = Path(manifest["views"]["side"]["best"])
    back_best = Path(manifest["views"]["back"]["best"])
    shutil.copyfile(side_best, OUT / "player_side_64.png")
    shutil.copyfile(back_best, OUT / "player_back_64.png")
    shutil.copyfile(FRONT_64, OUT / "player_front_64.png")
    manifest["front"] = str(OUT / "player_front_64.png")
    (OUT / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2))
    sheet(FRONT_64, side_best, back_best, side_all, back_all)


if __name__ == "__main__":
    main()
