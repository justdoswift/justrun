#!/usr/bin/env python3
"""把 ComfyUI 的 fp8_scaled 权重反量化成 fp16，给没有 fp8 算子的设备（如 Apple MPS）用。

用法：
    python3 tools/dequant_fp8.py <src.safetensors> <dst.safetensors>

规则：`xxx.weight`（F8_E4M3）+ `xxx.weight_scale`（F32 标量）→ `xxx.weight` fp16。
`input_scale` / `weight_scale` 这类只给 fp8 计算用的键会被丢掉。
"""

import sys

import torch
from safetensors import safe_open
from safetensors.torch import save_file


def main() -> None:
    if len(sys.argv) != 3:
        raise SystemExit("用法: dequant_fp8.py <src.safetensors> <dst.safetensors>")
    src, dst = sys.argv[1], sys.argv[2]

    with safe_open(src, framework="pt", device="cpu") as f:
        keys = list(f.keys())
        scales = {k: f.get_tensor(k) for k in keys if k.endswith("weight_scale")}
        out = {}
        for k in keys:
            if k.endswith(("weight_scale", "input_scale")):
                continue
            t = f.get_tensor(k)
            if t.dtype == torch.float8_e4m3fn:
                scale = scales.get(k + "_scale")
                if scale is None:
                    raise SystemExit(f"{k} 是 fp8 但没有对应 scale")
                out[k] = (t.to(torch.float32) * scale.to(torch.float32)).to(torch.float16).contiguous()
            else:
                out[k] = t.contiguous()
            if len(out) % 50 == 0:
                print(f"  {len(out)}/{len(keys)}", flush=True)

    print(f"写出 {dst}（{len(out)} 个张量）", flush=True)
    save_file(out, dst, metadata={"format": "pt"})


if __name__ == "__main__":
    main()
