# Forma 道具模板

硬表面道具用 [Forma](https://github.com/wrong-nebula/forma) 生成，角色、绑定、动画仍用 Blender。这里只放道具模板，不碰角色。

## 安装

原生 `forma` 已装到 `~/.local/bin/forma`（PATH 已包含）。换机器时：

```bash
git clone https://github.com/wrong-nebula/forma.git
cd forma
cargo build --release -p forma-cli
install -m 0755 target/release/forma ~/.local/bin/forma
```

> 用原生版，不要只用 `npx forma-3d`。npm/WASM 版不支持 `.blend` 导出，也不能 `load()` 本地 GLB。

## 用法

单个道具：

```bash
forma eval --strict \
  --out /tmp/arcade_cabinet.glb \
  --render /tmp/arcade_cabinet.png \
  tools/forma/arcade_cabinet.forma
```

全部道具：

```bash
tools/forma/build_props.sh /tmp/forma-props
```

每个模板都要看到 `WT=ok NM=0` 才算过；`--strict` 会在非流形时直接报错。导出格式支持 `.glb / .obj / .stl / .3mf / .step / .blend`（原生版）。

## 模板

| 文件 | 尺寸（米） | 用途 |
|---|---|---|
| `arcade_cabinet.forma` | 0.62 × 0.68 × 1.72 | 街机柜，正面朝 -Y |
| `crt_station.forma` | 1.28 × 0.66 × 1.12 | 网吧机位：桌子 + CRT + 键盘 |
| `school_gate.forma` | 3.80 × 0.50 × 2.54 | 校门：石柱 + 横梁 + 铁栅 + 校牌 |
| `street_lamp.forma` | 1.05 × 0.36 × 4.39 | 路灯，灯头朝 +X |
| `trash_can.forma` | 0.48 × 0.48 × 0.79 | 垃圾桶 |

约定：Z-up、单位米、正面朝 -Y；GLB 导出后是 Y-up，进 Blender/Godot 按引擎的坐标系处理。

## 边界

Forma 能做的：参数化硬表面、布尔、倒角、抽壳、阵列、GLB/STEP/STL/3MF/OBJ/.blend 导出、四视图 PNG、SVG 蓝图。

Forma 不能做的：骨骼、蒙皮、关键帧、动画曲线、雕刻、UV 绘制、贴图烘焙、灯光/场景渲染。角色和动画不要往这里放；GLB 里的动画经过 Forma 会被丢掉。
