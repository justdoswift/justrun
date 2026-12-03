# justanimate 角色/道具规格 v1

用 justanimate 做「生成 + 后处理」的底座，产出一套风格一致、能直接进 Godot 的 64px 素材。角色走路走 Blender 重定向/逐帧，不靠扩散模型出帧。

## 结论先行

- **64px 可用，32px 会糊**。现有 `docs/design/ja/contact.png` 已经证明：正面 128 很好，64 能用，32 糊。
- **单视图独立生成不行**。侧面没脸、老师和主角不是一套风格；必须用锚图 + 多候选 + 评分。
- **走路不能用扩散模型逐帧**。justanimate 的 README 也这么说；现有 `walk-strip.png` 的蒙皮把角色拽变形了，链路要先修。
- **最终仍需 10–20% 手修**。justanimate 是底座，不是终点；星露谷的手绘密度不可能全靠 AI。

## 规格

| 项 | 值 |
|---|---|
| 生成 | 1024²，Z-Image Turbo + pixel LoRA，8 steps，cfg 1 |
| 锚图 | 128px 正面，透明/白底，手修过；它是唯一风格源 |
| 工作尺寸 | 64×64（角色/道具）；128 用于肖像 |
| 最终尺寸 | 64×64（推荐）；32×32 只作现游戏兼容，必须手修 |
| 色板 | Endesga 32（`ja-pixel` 默认）或项目 `palette.json`，≤32 色 |
| 描边 | 1px，深色 `#2a1e18` |
| 锚点 | 脚底中心 `(32,63)`（64px）/ `(16,31)`（32px） |
| 视图 | front / back / side（side 镜像出右向） |
| 帧 | idle 2（bob 1px），walk 4（contact/pass）或 8（重定向），8 fps |
| 肖像 | 64×64 半身，3 表情（平静/疑心/生气） |
| 命名 | `{char}_{view}_{anim}_{frame}_{size}.png` |
| 导出 | `set_animation(strip N)` + `export_godot`；或 Godot `SpriteFrames` |

## 生成流程

1. **定锚图**：先出正面 128，挑最好的一张手修到满意。后面所有视图都以它为参考，不再换风格。
2. **每视图/帧出 4–6 个候选**：固定 prompt 模板 + 固定 seed 家族 + 锚图参考（Z-Image Omni 的 `LoadImage` 路径，`tools/gen_ja_ref.py` 已有雏形）。
3. **评分**：模型 score + 色板距离 + 包围盒高度 60–64 + 脚底锚点 + 轮廓面积 + 与锚图的颜色直方图距离；低于阈值重跑，不存。
4. **后处理**：`ja-pixel` 抠图 → 裁切 → 面积平均缩放（不能用 NEAREST）→ Endesga 32 量化 → 1px 描边 → 边距 1。
5. **手修**：侧面脸、手脚、描边断点；32px 最终必须手修。
6. **走路**：Blender 重定向（RigAnything + Mixamo）→ 正交渲染 8 帧 → `ja-frames` 对齐 → 64px strip；当前链路有蒙皮变形，先修 rig。备选：从侧面 idle 手绘 4 帧。
7. **导出**：`strip 8` + 8 fps；`export_godot` 到工程 `justanimate/`。

## Prompt 模板

固定后缀：

```text
16-color pixel art, thick dark outline, flat colors, no anti-aliasing,
plain solid white background, full body, big head, clean silhouette,
Stardew Valley style
```

- 正面：`the same character as the reference image, front view, standing, ...`
- 侧面：`the same character as the reference image, full body side view facing right, standing, same face, same hair, same outfit and colors, ...`
- 背面：`the same character as the reference image, full body back view, seen from behind, ...`
- 走路：`the same character as the reference image, side view facing right, one leg forward mid-step, walking pose, ...`

注意：Z-Image 的 cfg=1，**负面提示词不起作用**；排除网格/多物件只能靠正面描述。

## 验收

- 1× 可读：不看大图也能认出角色和动作。
- 色板 ≤32，描边 1px，无半透明边缘。
- 高度 60–64（64px），脚底锚点误差 ≤1px。
- 三视图同一发型/服装/色板；侧面有脸。
- 走路 4/8 帧循环接得上，脚底基线不抖。
- 和锚图并排看，像同一个角色。

## 需要改 justanimate 的地方

1. **`generate_sprite` / engine 增加 `anchor` 参数**：现在 MCP 只有 text + seed，`gen_ja_ref.py` 是旁路；把参考图变成正式能力。
2. **`ja-pixel` 增加 `--palette path.json`**：现在固定 Endesga 32，项目色板改不了。
3. **spec 驱动的批量**：一个 JSON 描述角色/视图/帧/尺寸/锚图，一次跑完并出 contact sheet + manifest。
4. **修 `ja-frames` / `retarget_walk.py` 的蒙皮变形**；或加 part-based 4 帧生成（头/躯干/手臂/腿分层平移）。
5. **一致性评分**：色板、高度、锚点、直方图距离，不只靠模型自带的 score。

## 试点

先做主角：64px，front/side/back 各 4 候选，walk 4 帧；产出 contact sheet + `player_*_64.png`；和当前 `assets/sprites/player_32.png`、星露谷参考并排。过了再扩到老师/妈妈/黄毛/网管。

### 试点结果（2026-12-03）

- 512×512 + 锚图：侧面两个候选都是糊纹理，不是完整角色；锚图在该分辨率下失效。
- 1024×1024 + 锚图：每步约 73 秒，一张约 9 分钟；之前的 1024 侧面是完整角色但没有脸。
- 结论：Z-Image + 锚图目前不能稳定出三视图；justanimate 继续用于单张正面/道具，角色转身和走路需要手绘或修 Blender retarget。
- 失败样张和记录：`docs/design/ja-pilot/`。

## 已知边界

- 32px 对细节多的角色偏小；justanimate 自己也在 README 里写了。
- 单物件可以，tileset / 无缝瓦片 / 场景背景它不做。
- 角色三视图和走路仍要手修；AI 只省掉起稿和量产的重复劳动。
