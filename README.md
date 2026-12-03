# 放学别走 · justrun

2005 年县城初中生逃课去网吧的像素潜行游戏。Godot 4.7，MIT 开源。

主角花永奇，一个县城初中的初二学生。一局 = 一天：早读躲过班主任溜出学校，放学在街区里搜、打、撤，18:30 前必须进家门，还要让妈妈相信你这一天。

当前进度 **M2「搜打撤」**：从早读溜出校门开始，搜刮、被黄毛堵、藏货、回家盘问和结算，已经能完整玩通一天。

| 早读 | 躲进隔间 | 查隔间 |
|---|---|---|
| ![早读](docs/m0-start.png) | ![躲进隔间](docs/m0-hidden.png) | ![查隔间](docs/m0-check.png) |

| 后巷 | 游戏厅 | 网吧 |
|---|---|---|
| ![后巷](docs/m1/start.png) | ![游戏厅](docs/m1/arcade.png) | ![网吧](docs/m1/netbar.png) |

| 楼道口 | 盘问 | 结算 |
|---|---|---|
| ![楼道口](docs/m1/home.png) | ![盘问](docs/m1/ask.png) | ![结算](docs/m1/result.png) |

## 现在能玩什么

**早读（08:05—08:30）**

- 班主任李老师在走廊巡逻，有视锥；看见你 0.7 秒就会追。
- 男厕三个隔间都能躲。她走到门口会问「里面有人吗」，这时**什么键都别按**，撑过 3 秒。
- 等她走出校门，从左边校门跑出去。08:30 前没出去，算被收铃。

**放学（16:30 出门，18:30 死线，1 游戏分钟 = 2 秒）**

- 后巷 → 小霸王游戏厅 → 红房子网吧 → 楼道口，四屏串起来的一条路，走过去就要花时间。
- 黄毛：第一次去游戏厅会被堵在后巷。给钱、动手、跑，三条路都要付代价；打输了掉血丢钱，打赢了涨风声。
- 搜：花盆底下 3 块钱、翻垃圾桶找作业本、井盖边捡通知单、网吧沙发缝摸点卡。
- 打：街机 1 元、上机 1 元，快乐涨得比什么都快，但每次都会留下痕迹（烟味、硬币响、脏衣服）。
- 藏货：点卡带在身上，回家会被妈妈翻出来；楼道口的电表箱能藏，代价是 2 分钟。
- 洗：厕所洗手、楼下拍衣服，洗掉一层痕迹，代价是 2 分钟——洗得越多，回家的余量越少。
- 17:40 妈妈回家。早于这个点到楼道口就能直接进门；晚了就得站在门口说话。
- 三问盘问：去哪了、跟谁、为什么。**痕迹会把借口一个个堵死**，说不出口的选项是灰的，右下角写着为什么说不出口。
- 判词四档：蒙混过关 / 问不出话 / 被戳了两下 / 露馅了，分别落到钱、快乐、怀疑和命上。

被抓、逃出、到家都有结算；结算后按 R 重来。

## 运行

1. 安装 [Godot 4.7](https://godotengine.org/download)。
2. 用 Godot 导入本目录的 `project.godot`，F5。

命令行：

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path .
```

## 操作

| 键 | 作用 |
|---|---|
| WASD / 方向键 | 移动 |
| Shift | 跑 |
| E | 交互（搜刮 / 上机 / 洗手 / 进门）、盘问时说出口 |
| ↑↓ | 盘问时选说法 |
| R | 结算后重开 |
| Esc | 退出 |

## 自检

```bash
scripts/check.sh
```

五段，全绿才算过：

| 段 | 看什么 |
|---|---|
| `tests/core_sim.gd` | 时钟、三属性、痕迹上限、黄毛三种结果、08:30 收铃、18:30 死线 |
| `tests/verdict_sim.gd` | 口供自洽度、被戳次数、判词档位、跨档位数值 |
| `tests/hud_metrics.gd` | 每条会画到屏幕上的字，按真实字号量一遍宽度，越界就报错 |
| `tests/loop_sim.gd` | 真开一局 `StreetRun`，把假按键塞进输入处理，从后巷一路走到进家门 |
| 两段 `AUTO` | 早读和放学各自动跑一局，都必须打印 `AUTO escaped` |

单独跑：

```bash
godot --headless --path . --script res://scripts/tests/loop_sim.gd
godot --headless --path . -- --run=street --stage=auto
```

截图舞台：`--run=school|street --stage=start|hidden|check|caught|escaped|arcade|netbar|home|ask|result`，配合 `--shot=/tmp/x.png --frames=40`。

## 结构

```
scripts/core/game.gd       纯逻辑：时钟、生命/金钱/快乐/怀疑、三段 run 的数值、结算
scripts/core/traces.gd     身上痕迹：加、洗、上限、右上角那条摘要
scripts/core/alibi.gd      口供题库：每个说法的前提、和哪些痕迹冲突、妈妈怎么问
scripts/core/verdict.gd    纯函数 judge()：自洽度 → 判词档位 → 数值增减
scripts/world/street.gd    四屏地块、可交互点、碰撞、代码绘制
scripts/world/npc_agent.gd 通用 NPC：巡逻↔追逐↔抓住，视锥、raycast、！？
scripts/ui/interrogation.gd 三问状态机：选、确认、能不能说、为什么不能说
scripts/scenes/school_run.gd 早读一段
scripts/scenes/street_run.gd 放学一段
scripts/main.gd            路由器：早读 → 放学
scripts/hud.gd             顶栏、痕迹条、目标、对话、盘问面板、结算
scripts/level.gd           教学楼一层：3/4 俯视布景、瓦片平铺、碰撞、光影
scripts/player.gd          主角：四向走路、跑步、蹲、躲进隔间
scripts/tests/             headless 自检（数值 / 口供 / 排版 / 输入回放）
assets/sprites/            四向三帧角色，64px 出图后缩到 32px
assets/tiles/              16/32px 无缝瓦片（tools/make_tiles.py 生成）
assets/props/              道具贴图（tools/make_props.py 生成）
assets/fonts/              Ark Pixel 12px（OFL）
tools/                     瓦片/道具/角色生成脚本
docs/                      各阶段截图与设计稿
```

## 开发

需要 Godot 4.7（`/Applications/Godot.app`）。直接跑：

```bash
godot --path .              # 从早读开始，逃出去后接放学
godot --path . -- --run=school   # 只跑早读
godot --path . -- --run=street   # 只跑放学
```

场景贴图是生成出来的，改完脚本要重新生成再跑：

```bash
python3 tools/make_tiles.py
python3 tools/make_props.py
```

## 素材与许可

- 角色用 sprite-sheet LoRA 出 64px 四向三帧，再缩到 32px（`tools/ja_sheet.py`）。
- 中文像素字体：**Ark Pixel**，SIL OFL 1.1，许可证见 `assets/fonts/OFL.txt`。
- 场景贴图由 `tools/make_tiles.py`（16/32px 无缝瓦片）和 `tools/make_props.py`（道具）生成；代码只画底色、光效和中文。
- 色板：暖灰水磨石 + 米白旧墙 + 墨绿墙裙，红色只留横幅和门牌做点睛。
- 本项目代码与自制素材以 **MIT** 许可开源，见 [LICENSE](LICENSE)。Ark Pixel 字体按其 OFL 1.1 单独授权。

## 下一步

- **M2 蒙混打磨**：怀疑跨天累积、妈妈记忆（上次说过什么）、更多借口和痕迹的组合。
- **M3 搜刮**：黄毛劫道（给钱 / 硬刚 / 跑 / 拿情报换命）、储物柜、战利品能存能丢。
- **M4 夜奔**：家里的反向潜行、包宿夜场、多天循环和存档。

完整设计见 [游戏规划](docs/design/game-plan.md)：搜打撤结构、痕迹/口供/盘问、黄毛与包宿、素材清单、里程碑与风险。
