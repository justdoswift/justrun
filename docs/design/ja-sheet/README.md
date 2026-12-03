# 主角 sheet · svntax 4-walk LoRA 结果

## 用了什么

| 组件 | 文件 | 许可 |
|---|---|---|
| 底模 | `flux-2-klein-base-4b-fp16.safetensors`（由 fp8_scaled 本地反量化，7.2GB） | Apache-2.0 |
| VAE | `flux2-vae.safetensors`（336MB） | Apache-2.0 |
| LoRA | `pixel_4walk_small_flux2_klein_base_4b_v1.safetensors`（92MB） | Apache-2.0 |
| 文本编码器 | `qwen_3_4b.safetensors`（本机已有） | Apache-2.0 |

来源：[`svntax-dev/pixel_spritesheet_4walk_small_lora_v1`](https://huggingface.co/svntax-dev/pixel_spritesheet_4walk_small_lora_v1)

## 怎么跑的

```bash
python3 tools/ja_sheet.py        # 锚图 -> 512×512 的 4×4 sheet
python3 tools/ja_sheet_cut.py    # 切格、去白底、对齐脚底、出 64/32
```

- 输入锚图：`docs/design/ja/boy_front_raw.png`
- 512×512，20 步，cfg 5，seed 20051109，MPS 上约 20 分钟
- 输出：`docs/design/ja-sheet/`

## 结果

四行 = 下 / 左 / 右 / 上；每行 3 帧走路（第 4 格是动作帧，未采用）。

| 文件 | 内容 |
|---|---|
| `player_sheet_512.png` | 原始 4×4 sheet |
| `player_sheet_1024.png` | 2× 预览 |
| `player_{down,left,right,up}_{96,64,48}.png` | 每方向 3 帧横条，三档尺寸 |
| `player_walk_loop_{96,64,48}.png` | 4 方向 × 4 拍循环条（0,1,2,1） |
| `contact_{96,64,48}.png` | 检查图 |

## 结论

- **一致性这次是对的**：四个方向同一套校服、书包、发型、比例，锚图 + 任务型 LoRA 起效了。
- **原始尺寸是 52×96**，1:1 真像素；不是 32×32 放大出来的。
- **导出用面积平均（BOX）**：最近邻会每隔一个像素丢掉一个，描边和眼睛会碎。
- **96px 直接可用**；64px 用面积平均后仍清晰；48px 开始丢细节。
- 走路 3 帧按 `0,1,2,1` 播，两脚各迈一次，首尾接得上。
- MPS 上 20 分钟一张。

## 已知问题

- 底模 fp8 在 MPS 上不支持，必须用 `tools/dequant_fp8.py` 转 fp16（或直接下 bf16）。
- 去背从四边泛洪，只去掉和边缘连通的白色；衣服白条保留，但边缘可能留 1px 白，需要时手修。
- 3 帧走路循环里「并脚」那帧出现两次，节奏略顿；要更顺需手绘第 4 帧。

