extends Node2D

## 放学后的街区：后巷 → 小霸王游戏厅 → 红房子网吧 → 回家路。
## 一屏一个房间，走到门口按 E 换房间；场景全部代码绘制。

signal spot_used(id: String, spot: Dictionary)
signal room_entered(id: String)

## 画法沿用学校的「60/30/10 + 材质锚定 + 接触阴影 + 冷暖双色温」：
##   60% 主底色  傍晚灰青 / 旧砖 / 暗室内墙
##   30% 材质中灰 沥青 / 旧木 / 铁 / 瓷砖
##   10% 点睛    暖路灯 / 红招牌 / 黄铜 / 暖窗光
## 街区的夜景靠暖灯压冷底，不用荧光青紫。

# ---- 60% 主底色 ----
const BASE_DEEP := Color("#15181f")
const BASE_SHADOW := Color("#1e232c")
const SKY_HIGH := Color("#1c2130")
const SKY_LOW := Color("#2b3242")
const ASPHALT := Color("#43474d")
const ASPHALT_DARK := Color("#35383e")
const ASPHALT_LIGHT := Color("#4f535a")
const BRICK := Color("#66504b")
const BRICK_LIGHT := Color("#77605a")
const BRICK_DARK := Color("#4d3c39")
const ARCADE_WALL := Color("#332c31")
const ARCADE_FLOOR := Color("#3a333a")
const ARCADE_FLOOR_DARK := Color("#2b252b")
const NET_WALL := Color("#31353c")
const NET_FLOOR := Color("#383b41")
const NET_FLOOR_DARK := Color("#2a2d32")

# ---- 30% 材质中灰 ----
const WOOD := Color("#6b4a34")
const WOOD_LIGHT := Color("#8a6547")
const WOOD_DARK := Color("#42301f")
const TILE := Color("#8d9490")
const TILE_LIGHT := Color("#a5aaa4")
const TILE_DARK := Color("#6a716d")
const IRON := Color("#5a615f")
const IRON_LIGHT := Color("#7c8481")
const IRON_DARK := Color("#3a403f")
const STONE := Color("#7a7b74")

# ---- 10% 点睛 ----
const ACCENT_RED := Color("#a33b34")
const ACCENT_RED_DEEP := Color("#7a2622")
const BRASS := Color("#c9a35c")
const WARM_LIGHT := Color("#f0d9a8")
const WARM_GLOW := Color(0.94, 0.85, 0.66, 0.10)
const COLD_GLOW := Color(0.55, 0.68, 0.78, 0.09)

# ---- UI / 角色用，保持可读 ----
const INK := Color("#15181f")
const WHITE := Color("#e8e4d8")
const GRAY := Color("#9aa09a")
const YELLOW := WARM_LIGHT

const BAND_TOP := 76.0
const BAND_BOTTOM := 204.0

const ROOMS := {
	"alley": {
		"name": "后巷",
		"decay": 0.5,
		"spawn": {"left": Vector2(34, 150), "right": Vector2(440, 150), "climb": Vector2(430, 150)},
		"walls": [Rect2(352, 76, 14, 40), Rect2(20, 76, 10, 44)],
		"spots": [
			{"id": "jar", "at": Vector2(292, 178), "r": 30, "label": "花盆底下"},
			{"id": "trash", "at": Vector2(242, 172), "r": 28, "label": "翻垃圾桶找作业本"},
			{"id": "notice", "at": Vector2(196, 186), "r": 26, "label": "井盖边上的纸"},
			{"id": "climb", "at": Vector2(420, 96), "r": 34, "label": "翻矮墙抄近路"},
			{"id": "to_arcade", "at": Vector2(460, 140), "r": 34, "label": "去小霸王游戏厅", "to": "arcade", "side": "left", "cost": 3},
		],
	},
	"arcade": {
		"name": "小霸王游戏厅",
		"decay": 0.0,
		"spawn": {"left": Vector2(34, 150), "right": Vector2(436, 150), "climb": Vector2(430, 150)},
		"walls": [],
		"spots": [
			{"id": "arcade", "at": Vector2(158, 176), "r": 34, "label": "打一局街机 1 元"},
			{"id": "arcade", "at": Vector2(216, 176), "r": 34, "label": "打一局街机 1 元"},
			{"id": "claw", "at": Vector2(330, 178), "r": 32, "label": "抓娃娃 1 元"},
			{"id": "wash", "at": Vector2(414, 96), "r": 30, "label": "厕所洗把脸 2 分钟"},
			{"id": "to_alley", "at": Vector2(20, 140), "r": 34, "label": "回后巷", "to": "alley", "side": "right", "cost": 3},
			{"id": "to_netbar", "at": Vector2(462, 140), "r": 34, "label": "去红房子网吧", "to": "netbar", "side": "left", "cost": 5},
		],
	},
	"netbar": {
		"name": "红房子网吧",
		"decay": 0.0,
		"spawn": {"left": Vector2(34, 150), "right": Vector2(436, 150), "climb": Vector2(430, 150)},
		"walls": [Rect2(60, 168, 60, 14), Rect2(372, 168, 62, 14)],
		"spots": [
			{"id": "counter", "at": Vector2(92, 150), "r": 32, "label": "吧台买泡面 2 元"},
			{"id": "sofa", "at": Vector2(80, 198), "r": 30, "label": "摸沙发缝 3 分钟"},
			{"id": "classmate", "at": Vector2(152, 196), "r": 26, "label": "蹲在地上补作业的小胖"},
			{"id": "seat", "at": Vector2(196, 176), "r": 34, "label": "机位 · 交钱上机"},
			{"id": "seat", "at": Vector2(268, 176), "r": 34, "label": "机位 · 交钱上机"},
			{"id": "seat", "at": Vector2(340, 176), "r": 34, "label": "机位 · 交钱上机"},
			{"id": "wash", "at": Vector2(414, 96), "r": 30, "label": "厕所洗把脸 2 分钟"},
			{"id": "to_arcade", "at": Vector2(20, 140), "r": 34, "label": "回游戏厅", "to": "arcade", "side": "right", "cost": 5},
			{"id": "to_home", "at": Vector2(462, 140), "r": 34, "label": "出门回家 8 分钟", "to": "wayhome", "side": "left", "cost": 8},
		],
	},
	"wayhome": {
		"name": "楼道口",
		"decay": 0.5,
		"spawn": {"left": Vector2(34, 150), "right": Vector2(436, 150), "climb": Vector2(430, 150)},
		"walls": [Rect2(84, 176, 56, 16), Rect2(236, 76, 12, 40)],
		"spots": [
			{"id": "clean", "at": Vector2(110, 168), "r": 32, "label": "在楼下收拾一下 3 分钟"},
			{"id": "stash", "at": Vector2(280, 194), "r": 30, "label": "藏货 2 分钟"},
			{"id": "door_home", "at": Vector2(452, 130), "r": 36, "label": "上楼回家"},
		],
	},
}

var room_id := "alley"
var font: Font
var glow := 0.0
var hiding_here := false
var mom_present := false
var walls_root: Node2D

var _used := {}
var _mom_tex: Texture2D
var _hood_tex: Texture2D
var hood_present := false


func _ready() -> void:
	z_index = 0
	font = load("res://assets/fonts/ark12.ttf")
	if font == null:
		font = ThemeDB.fallback_font
	walls_root = Node2D.new()
	add_child(walls_root)
	_build_walls()
	queue_redraw()


func _process(delta: float) -> void:
	glow = fmod(glow + delta * 1.7, TAU)
	queue_redraw()


func room() -> Dictionary:
	return ROOMS[room_id]


func room_name() -> String:
	return room()["name"]


func decay() -> float:
	return float(room()["decay"])


func spawn_at(side: String) -> Vector2:
	return room()["spawn"].get(side, room()["spawn"]["left"])


func enter(id: String, side: String) -> void:
	room_id = id
	hiding_here = false
	_build_walls()
	room_entered.emit(id)
	queue_redraw()


func nearest_spot(pos: Vector2) -> Dictionary:
	var best := {}
	var best_d := 1e9
	for spot in room()["spots"]:
		var d: float = pos.distance_to(spot["at"])
		if d <= float(spot["r"]) and d < best_d:
			best_d = d
			best = spot
	return best


func spot_by_id(id: String) -> Dictionary:
	for spot in room()["spots"]:
		if spot["id"] == id:
			return spot
	return {}


func is_used(key: String) -> bool:
	return _used.has(key)


func mark_used(key: String) -> void:
	_used[key] = true


func set_hidden(value: bool) -> void:
	hiding_here = value
	queue_redraw()


func _build_walls() -> void:
	for child in walls_root.get_children():
		child.queue_free()
	add_wall(Rect2(0, 0, 480, BAND_TOP))
	add_wall(Rect2(0, 232, 480, 270 - 232))
	# 左右边界，别让他走出画外
	add_wall(Rect2(-10, 0, 10, 270))
	add_wall(Rect2(480, 0, 10, 270))
	for rect in room()["walls"]:
		add_wall(rect)


func add_wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size * 0.5
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	walls_root.add_child(body)


# ---------------------------------------------------------------- 绘制工具

## 接触阴影：物件脚下的一圈暗，靠抖动而不是半透明，免得糊成灰雾
func _contact(pos: Vector2, rx: float, ry: float, strength := 0.5) -> void:
	var rings := 3
	for i in rings:
		var f := 1.0 - i * 0.26
		var col := Color(0.06, 0.07, 0.09, strength * (0.30 - i * 0.07))
		_ellipse(pos, rx * f, ry * f, col)


func _ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)


## 旧砖墙：错缝、只留两种低饱和砖色，不画大网格
func _brick_wall(rect: Rect2) -> void:
	draw_rect(rect, BRICK_DARK)
	var row := 0
	var y := rect.position.y
	while y < rect.position.y + rect.size.y - 1:
		var x := rect.position.x - (19.0 if row % 2 else 0.0)
		while x < rect.position.x + rect.size.x:
			var left := maxf(x + 1.0, rect.position.x)
			var right := minf(x + 37.0, rect.position.x + rect.size.x)
			var h := minf(9.0, rect.position.y + rect.size.y - y - 1.0)
			if right - left > 1.0 and h > 0.0:
				draw_rect(Rect2(left, y + 1, right - left, h), BRICK)
				draw_rect(Rect2(left, y + 1, right - left, 1), BRICK_LIGHT)
			x += 38.0
		y += 11.0
		row += 1


## 沥青：细碎颗粒，两种低饱和灰
func _asphalt(rect: Rect2, seed_base := 0) -> void:
	draw_rect(rect, ASPHALT)
	var y := rect.position.y
	while y < rect.position.y + rect.size.y:
		var x := rect.position.x
		while x < rect.position.x + rect.size.x:
			var n := int(x * 5.0 + y * 11.0 + seed_base) % 13
			if n == 0:
				draw_rect(Rect2(x, y, 2, 1), ASPHALT_DARK)
			elif n == 4:
				draw_rect(Rect2(x, y, 1, 1), ASPHALT_LIGHT)
			x += 5.0
		y += 4.0


## 灯光落在地上：中心亮、边缘透明的径向渐变，避免硬边灰斑
func _light_pool(center: Vector2, rx: float, ry: float, tint := WARM_LIGHT, strength := 0.06) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	pts.append(center)
	cols.append(Color(tint, strength))
	for i in 21:
		var a := TAU * i / 20.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
		cols.append(Color(tint, 0.0))
	draw_polygon(pts, cols)


func _draw_vignette() -> void:
	draw_rect(Rect2(0, 0, 480, 3), Color(BASE_DEEP, 0.5))
	draw_rect(Rect2(0, 267, 480, 3), Color(BASE_DEEP, 0.5))
	draw_rect(Rect2(0, 0, 3, 270), Color(BASE_DEEP, 0.5))
	draw_rect(Rect2(477, 0, 3, 270), Color(BASE_DEEP, 0.5))


# ---------------------------------------------------------------- 绘制

func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), BASE_DEEP)
	match room_id:
		"alley":
			_draw_alley()
		"arcade":
			_draw_arcade()
		"netbar":
			_draw_netbar()
		"wayhome":
			_draw_wayhome()
	_draw_spot_marks()
	_draw_vignette()


func _draw_spot_marks() -> void:
	for spot in room()["spots"]:
		var at: Vector2 = spot["at"]
		if at.y > BAND_BOTTOM or int(spot["r"]) < 30:
			continue
		var pulse := 0.25 + 0.15 * sin(glow)
		draw_circle(at + Vector2(0, -18), 2.0, Color(WARM_LIGHT, pulse))



func _draw_alley() -> void:
	# 傍晚的天：上暗下亮，只露出楼顶一条
	draw_rect(Rect2(0, 0, 480, 76), SKY_HIGH)
	for i in 4:
		draw_rect(Rect2(0, 28 + i * 12, 480, 12), Color(SKY_LOW, 0.20 + i * 0.10))
	# 对面的旧砖楼（60%）
	_brick_wall(Rect2(0, 6, 480, 70))
	# 傍晚的冷光压一层，把砖的红色拉回灰
	draw_rect(Rect2(0, 6, 480, 70), Color(SKY_LOW, 0.12))
	draw_rect(Rect2(0, 6, 480, 3), Color(BASE_SHADOW, 0.8))
	draw_rect(Rect2(0, 72, 480, 4), BASE_SHADOW)
	# 卷帘门（30% 铁灰）
	_contact(Vector2(155, 75), 62, 4, 0.55)
	draw_rect(Rect2(96, 22, 118, 52), IRON_DARK)
	for i in 9:
		draw_rect(Rect2(98, 24 + i * 6, 114, 4), IRON if i % 2 else IRON_DARK)
		draw_rect(Rect2(98, 24 + i * 6, 114, 1), IRON_LIGHT)
	draw_rect(Rect2(96, 22, 118, 2), IRON_DARK)
	draw_rect(Rect2(96, 74, 118, 2), BASE_SHADOW)
	# 门上的手写箭头（10% 暖黄，顶栏 0–24 之下）
	draw_string(font, Vector2(104, 52), "红房子 →", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(WARM_LIGHT, 0.9))
	# 电线
	draw_line(Vector2(0, 12), Vector2(480, 20), Color(BASE_SHADOW, 0.8), 1.0)
	draw_line(Vector2(0, 18), Vector2(480, 8), Color(BASE_SHADOW, 0.55), 1.0)
	# 路灯：灯头压到 30 以下，别钻进顶栏
	draw_rect(Rect2(356, 30, 3, 46), IRON_DARK)
	draw_rect(Rect2(350, 28, 15, 3), IRON)
	draw_circle(Vector2(357, 33), 5.0, WARM_LIGHT)
	_ellipse(Vector2(357, 33), 15, 11, Color(WARM_LIGHT, 0.07))
	# 路面（60% 沥青）
	_asphalt(Rect2(0, 76, 480, 194), 0)
	draw_rect(Rect2(0, 76, 480, 3), Color(BASE_SHADOW, 0.55))
	draw_rect(Rect2(0, 198, 480, 6), Color(BASE_SHADOW, 0.30))
	for i in 16:
		draw_rect(Rect2(0, 269 - i, 480, 1), Color(BASE_SHADOW, 0.02 + i * 0.013))
	# 路灯的光池：暖色只落在灯下一小片
	_light_pool(Vector2(357, 122), 58, 20)
	# 井盖
	_contact(Vector2(196, 187), 11, 5, 0.55)
	draw_circle(Vector2(196, 186), 9.0, IRON_DARK)
	draw_circle(Vector2(196, 186), 7.0, IRON)
	for i in 3:
		draw_rect(Rect2(192, 183 + i * 3, 8, 1), IRON_DARK)
	# 积水：冷色反光，不用青
	_ellipse(Vector2(318, 194), 26, 5, Color(0.55, 0.68, 0.78, 0.10))
	draw_rect(Rect2(306, 192, 28, 2), Color(0.62, 0.72, 0.78, 0.12))
	# 下水道口
	draw_rect(Rect2(150, 206, 20, 3), IRON_DARK)
	# 花盆（存钱罐）
	_contact(Vector2(293, 182), 13, 4, 0.6)
	draw_rect(Rect2(282, 168, 22, 14), WOOD_DARK)
	draw_rect(Rect2(282, 168, 22, 2), WOOD_LIGHT)
	draw_rect(Rect2(284, 170, 18, 1), Color(WOOD, 0.8))
	draw_circle(Vector2(288, 164), 6.0, Color("#4c5a50"))
	draw_circle(Vector2(296, 162), 5.0, Color("#5d6b5c"))
	# 垃圾桶
	_contact(Vector2(242, 182), 12, 4, 0.55)
	draw_rect(Rect2(232, 158, 20, 24), IRON)
	draw_rect(Rect2(232, 158, 20, 1), IRON_LIGHT)
	draw_rect(Rect2(230, 155, 24, 4), IRON_DARK)
	draw_rect(Rect2(238, 162, 8, 2), IRON_DARK)
	# 二八自行车
	_draw_bike(Vector2(52, 168))
	# 黄毛堵在去游戏厅的路口
	if hood_present:
		_draw_hood(Vector2(374, 158))
	# 矮墙（翻墙点）：砖 + 石压顶
	_contact(Vector2(430, 201), 40, 6, 0.6)
	_brick_wall(Rect2(392, 130, 76, 74))
	draw_rect(Rect2(390, 128, 80, 5), STONE)
	draw_rect(Rect2(390, 128, 80, 1), TILE_LIGHT)
	draw_rect(Rect2(392, 130, 76, 1), BASE_SHADOW)
	# 墙外网吧的暖光（10% 点睛，不用霓虹绿/紫）
	var pulse := 0.55 + 0.15 * sin(glow)
	draw_string(font, Vector2(394, 122), "红房子网吧", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(WARM_LIGHT, pulse))
	draw_rect(Rect2(396, 130, 68, 6), Color(WARM_LIGHT, 0.10 + 0.04 * sin(glow)))


func _draw_bike(origin: Vector2) -> void:
	_contact(origin + Vector2(2, 13), 17, 4, 0.5)
	draw_arc(origin + Vector2(-8, 6), 7.0, 0, TAU, 14, IRON_DARK, 1.5)
	draw_arc(origin + Vector2(12, 6), 7.0, 0, TAU, 14, IRON_DARK, 1.5)
	draw_line(origin + Vector2(-8, 6), origin + Vector2(2, -6), IRON, 1.5)
	draw_line(origin + Vector2(2, -6), origin + Vector2(12, 6), IRON, 1.5)
	draw_line(origin + Vector2(-8, 6), origin + Vector2(4, 8), IRON, 1.5)
	draw_line(origin + Vector2(4, 8), origin + Vector2(12, 6), IRON, 1.5)
	draw_line(origin + Vector2(2, -6), origin + Vector2(6, -9), IRON_LIGHT, 1.5)
	draw_rect(Rect2(origin + Vector2(-12, -2), Vector2(7, 2)), WOOD_DARK)


func _draw_hood(feet: Vector2) -> void:
	if _hood_tex == null and ResourceLoader.exists("res://assets/sprites/hood_32.png"):
		_hood_tex = load("res://assets/sprites/hood_32.png")
	_contact(feet, 11, 3, 0.6)
	if _hood_tex != null:
		draw_texture(_hood_tex, feet + Vector2(-16, -32))
	else:
		draw_rect(Rect2(feet + Vector2(-6, -20), Vector2(12, 20)), ACCENT_RED)
		draw_rect(Rect2(feet + Vector2(-5, -28), Vector2(10, 9)), Color("#efb08c"))
		draw_rect(Rect2(feet + Vector2(-6, -30), Vector2(12, 4)), BRASS)
	draw_string(font, Vector2(feet.x - 16, feet.y - 40), "黄毛", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(ACCENT_RED, 0.9))



func _draw_arcade() -> void:
	# 室内：暗暖灰，靠材质区分，不靠紫
	draw_rect(Rect2(0, 0, 480, 76), ARCADE_WALL)
	draw_rect(Rect2(0, 76, 480, 194), ARCADE_FLOOR)
	draw_rect(Rect2(0, 72, 480, 4), BASE_SHADOW)
	# 地面：地砖缝 + 墙脚影
	for y in range(76, 270, 24):
		draw_rect(Rect2(0, y, 480, 1), Color(ARCADE_FLOOR_DARK, 0.7))
	for x in range(0, 480, 48):
		draw_rect(Rect2(x, 76, 1, 194), Color(ARCADE_FLOOR_DARK, 0.45))
	draw_rect(Rect2(0, 76, 480, 4), Color(BASE_SHADOW, 0.6))
	# 招牌：暗底红边 + 暖字，10% 点睛不用霓虹
	draw_rect(Rect2(20, 34, 252, 32), Color("#2a2226"))
	draw_rect(Rect2(20, 34, 252, 2), ACCENT_RED)
	draw_rect(Rect2(20, 64, 252, 2), ACCENT_RED_DEEP)
	draw_string(font, Vector2(30, 58), "小霸王", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(WARM_LIGHT, 0.92))
	draw_string(font, Vector2(118, 57), "游戏厅", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, BRASS)
	_ellipse(Vector2(146, 66), 118, 10, Color(WARM_LIGHT, 0.035))
	# 街机柜 ×3
	for i in 3:
		_draw_arcade_cabinet(Vector2(132 + i * 58, 100))
	# 娃娃机
	_draw_claw_machine(Vector2(304, 112))
	# 厕所门（上墙）
	_contact(Vector2(414, 78), 24, 3, 0.45)
	draw_rect(Rect2(392, 44, 44, 32), WOOD_DARK)
	draw_rect(Rect2(394, 46, 40, 30), IRON_DARK)
	draw_rect(Rect2(394, 46, 40, 1), IRON)
	draw_rect(Rect2(406, 56, 16, 14), Color("#1b2530"))
	draw_string(font, Vector2(400, 42), "厕所", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, GRAY)
	# 左右出口门洞的暗
	draw_rect(Rect2(0, 100, 16, 88), Color(BASE_DEEP, 0.75))
	draw_rect(Rect2(464, 100, 16, 88), Color(BASE_DEEP, 0.75))
	draw_string(font, Vector2(2, 96), "←后巷", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(GRAY, 0.7))
	draw_string(font, Vector2(440, 96), "网吧→", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(WARM_LIGHT, 0.7))
	# 地上零星的烟头和纸屑
	draw_rect(Rect2(88, 196, 3, 1), Color(WHITE, 0.28))
	draw_rect(Rect2(286, 202, 2, 2), Color(WHITE, 0.22))
	draw_rect(Rect2(410, 170, 4, 1), Color(IRON_LIGHT, 0.4))


func _draw_arcade_cabinet(origin: Vector2) -> void:
	var w := 40.0
	var h := 84.0
	_contact(origin + Vector2(w * 0.5, h + 3), w * 0.55, 4, 0.55)
	draw_rect(Rect2(origin, Vector2(w, h)), IRON_DARK)
	draw_rect(Rect2(origin, Vector2(w, 1)), IRON)
	draw_rect(Rect2(origin + Vector2(0, h), Vector2(w, 2)), BASE_SHADOW)
	# 灯箱招牌（10% 红）
	draw_rect(Rect2(origin + Vector2(2, 2), Vector2(w - 4, 6)), ACCENT_RED_DEEP)
	draw_rect(Rect2(origin + Vector2(2, 2), Vector2(w - 4, 1)), Color("#b8503f"))
	# 屏幕：暖色荧光，不用青绿
	var screen := Rect2(origin + Vector2(5, 10), Vector2(w - 10, 30))
	draw_rect(screen.grow(2), BASE_SHADOW)
	draw_rect(screen, Color("#0f1317"))
	var flick := 0.55 + 0.45 * sin(glow * 2.3 + origin.x)
	draw_rect(screen.grow(-2), Color(WARM_LIGHT, 0.14 * flick))
	for i in 4:
		draw_rect(Rect2(screen.position + Vector2(4, 6 + i * 6), Vector2(24 - i * 4, 2)), Color(WARM_LIGHT, 0.45 * flick))
	# 控制台
	draw_rect(Rect2(origin + Vector2(2, 46), Vector2(w - 4, 12)), Color("#241f24"))
	draw_rect(Rect2(origin + Vector2(2, 46), Vector2(w - 4, 1)), IRON)
	draw_circle(origin + Vector2(11, 52), 3.0, ACCENT_RED)
	draw_circle(origin + Vector2(20, 52), 3.0, BRASS)
	draw_circle(origin + Vector2(30, 52), 2.5, TILE)
	# 投币口
	draw_rect(Rect2(origin + Vector2(16, 64), Vector2(8, 12)), Color("#0f1317"))
	draw_rect(Rect2(origin + Vector2(18, 66), Vector2(4, 2)), BRASS)
	# 屏幕照亮周围
	_ellipse(origin + Vector2(w * 0.5, 24), 30, 26, Color(WARM_LIGHT, 0.03 * flick))


func _draw_claw_machine(origin: Vector2) -> void:
	var w := 64.0
	var h := 76.0
	_contact(origin + Vector2(w * 0.5, h + 3), w * 0.6, 5, 0.55)
	draw_rect(Rect2(origin, Vector2(w, h)), IRON_DARK)
	draw_rect(Rect2(origin, Vector2(w, 3)), ACCENT_RED_DEEP)
	# 玻璃柜
	draw_rect(Rect2(origin + Vector2(5, 6), Vector2(w - 10, 40)), Color("#141a20"))
	draw_rect(Rect2(origin + Vector2(5, 6), Vector2(w - 10, 40)), COLD_GLOW)
	draw_rect(Rect2(origin + Vector2(5, 6), Vector2(w - 10, 1)), Color(0.62, 0.72, 0.78, 0.25))
	var plush := [ACCENT_RED, BRASS, TILE, Color("#4c5a50"), Color("#a87050")]
	for i in 5:
		draw_circle(origin + Vector2(14 + (i % 3) * 14, 34 + int(i / 3) * 8), 4.0, plush[i])
	draw_line(origin + Vector2(w * 0.5, 8), origin + Vector2(w * 0.5, 24), IRON_LIGHT, 1.0)
	draw_rect(Rect2(origin + Vector2(w * 0.5 - 3, 24), Vector2(6, 4)), IRON_LIGHT)
	# 下面的出货口
	draw_rect(Rect2(origin + Vector2(10, 54), Vector2(w - 20, 14)), Color("#0f1317"))
	draw_rect(Rect2(origin + Vector2(w - 16, 52), Vector2(6, 6)), BRASS)



func _draw_netbar() -> void:
	# 室内：冷灰蓝，靠材质分层
	draw_rect(Rect2(0, 0, 480, 76), NET_WALL)
	draw_rect(Rect2(0, 76, 480, 194), NET_FLOOR)
	draw_rect(Rect2(0, 72, 480, 4), BASE_SHADOW)
	# 地面
	for y in range(76, 270, 24):
		draw_rect(Rect2(0, y, 480, 1), Color(NET_FLOOR_DARK, 0.7))
	for x in range(0, 480, 48):
		draw_rect(Rect2(x, 76, 1, 194), Color(NET_FLOOR_DARK, 0.4))
	draw_rect(Rect2(0, 76, 480, 4), Color(BASE_SHADOW, 0.6))
	# 吊扇：挪到招牌左侧的空墙，别压在招牌上
	draw_line(Vector2(170, 24), Vector2(170, 42), IRON_DARK, 1.0)
	draw_circle(Vector2(170, 42), 3.0, IRON)
	var ang := glow * 0.8
	for i in 3:
		var a := ang + TAU * i / 3.0
		draw_line(Vector2(170, 42), Vector2(170 + cos(a) * 22, 42 + sin(a) * 5), Color(IRON_LIGHT, 0.75), 2.0)
	# 墙上的禁令牌（反讽）：旧纸 + 红章
	draw_rect(Rect2(34, 26, 104, 22), Color("#d8d2bd"))
	draw_rect(Rect2(34, 26, 104, 1), WHITE)
	draw_string(font, Vector2(38, 41), "禁止未成年人入内", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, INK)
	draw_rect(Rect2(124, 38, 8, 8), Color(ACCENT_RED, 0.85))
	# 招牌：暗底红边，红字只做点睛
	draw_rect(Rect2(190, 34, 146, 30), Color("#241c22"))
	draw_rect(Rect2(190, 34, 146, 2), ACCENT_RED)
	draw_rect(Rect2(190, 62, 146, 2), ACCENT_RED_DEEP)
	draw_string(font, Vector2(200, 57), "红房子网吧", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(ACCENT_RED, 0.92))
	_ellipse(Vector2(263, 62), 70, 8, Color(ACCENT_RED, 0.06 + 0.02 * sin(glow)))
	# 机位桌
	for i in 3:
		_draw_station(Vector2(170 + i * 72, 108), i)
	# 吧台
	_contact(Vector2(92, 188), 50, 5, 0.55)
	draw_rect(Rect2(44, 150, 96, 18), Color("#3d332b"))
	draw_rect(Rect2(44, 150, 96, 3), WOOD_LIGHT)
	draw_rect(Rect2(44, 168, 96, 36), Color("#332c26"))
	draw_rect(Rect2(44, 168, 96, 1), Color("#3d332b"))
	# 吧台吊灯：暖色点睛，压住整个冷蓝室内
	draw_line(Vector2(92, 76), Vector2(92, 104), IRON_DARK, 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(80, 104), Vector2(104, 104), Vector2(99, 112), Vector2(85, 112)]), IRON_DARK)
	draw_rect(Rect2(85, 112, 14, 2), WARM_LIGHT)
	_light_pool(Vector2(92, 148), 46, 22, WARM_LIGHT, 0.03)
	# 吧台上的泡面与烟
	draw_rect(Rect2(56, 142, 18, 8), Color("#d8d2bd"))
	draw_rect(Rect2(58, 144, 14, 4), Color("#a87050"))
	draw_rect(Rect2(84, 144, 12, 6), ACCENT_RED)
	draw_rect(Rect2(84, 144, 12, 1), Color("#b8503f"))
	draw_rect(Rect2(108, 143, 10, 7), WHITE)
	draw_rect(Rect2(110, 146, 6, 2), ACCENT_RED)
	# 沙发（摸沙发缝）
	_contact(Vector2(92, 202), 38, 4, 0.5)
	draw_rect(Rect2(56, 184, 72, 18), Color("#3d3a36"))
	draw_rect(Rect2(56, 184, 72, 4), Color("#4c4842"))
	draw_rect(Rect2(56, 184, 72, 1), Color("#5d5951"))
	draw_rect(Rect2(60, 190, 64, 8), Color("#35322e"))
	for i in 3:
		draw_rect(Rect2(64 + i * 22, 190, 16, 1), Color("#2a2724"))
	# 厕所门
	_contact(Vector2(414, 78), 24, 3, 0.45)
	draw_rect(Rect2(392, 44, 44, 32), WOOD_DARK)
	draw_rect(Rect2(394, 46, 40, 30), IRON_DARK)
	draw_rect(Rect2(394, 46, 40, 1), IRON)
	draw_rect(Rect2(406, 56, 16, 14), Color("#1b2530"))
	draw_string(font, Vector2(400, 42), "厕所", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, GRAY)
	# 出口
	draw_rect(Rect2(0, 100, 16, 88), Color(BASE_DEEP, 0.75))
	draw_rect(Rect2(464, 100, 16, 88), Color(BASE_DEEP, 0.75))
	draw_string(font, Vector2(2, 96), "←游戏厅", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(GRAY, 0.7))
	draw_string(font, Vector2(436, 96), "回家→", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(WARM_LIGHT, 0.75))
	# 烟雾：极淡，别糊屏
	for i in 5:
		var y := 70.0 + i * 18 + sin(glow + i) * 3.0
		draw_rect(Rect2(0, y, 480, 1), Color(WHITE, 0.025))


func _draw_station(origin: Vector2, index: int) -> void:
	# 椅子先画，被桌子压住一点，接触阴影落在椅子上
	_contact(origin + Vector2(32, 100), 24, 4, 0.5)
	draw_rect(Rect2(origin + Vector2(20, 86), Vector2(24, 16)), Color("#2b3242"))
	draw_rect(Rect2(origin + Vector2(22, 80), Vector2(20, 6)), Color("#38445c"))
	draw_rect(Rect2(origin + Vector2(20, 102), Vector2(24, 1)), Color(BASE_SHADOW, 0.6))
	# 桌子
	_contact(origin + Vector2(32, 98), 34, 3, 0.45)
	draw_rect(Rect2(origin + Vector2(0, 66), Vector2(64, 8)), Color("#3a4257"))
	draw_rect(Rect2(origin + Vector2(0, 66), Vector2(64, 1)), Color("#4d576e"))
	draw_rect(Rect2(origin + Vector2(4, 74), Vector2(4, 24)), IRON_DARK)
	draw_rect(Rect2(origin + Vector2(56, 74), Vector2(4, 24)), IRON_DARK)
	# CRT 显示器
	draw_rect(Rect2(origin + Vector2(10, 14), Vector2(44, 40)), Color("#2b3242"))
	draw_rect(Rect2(origin + Vector2(10, 14), Vector2(44, 1)), Color("#4d576e"))
	draw_rect(Rect2(origin + Vector2(12, 16), Vector2(40, 32)), Color("#0b1119"))
	var flick := 0.6 + 0.4 * sin(glow * 3.0 + index * 1.7)
	draw_rect(Rect2(origin + Vector2(14, 18), Vector2(36, 28)), Color(0.45, 0.58, 0.66, 0.18 * flick))
	for i in 3:
		draw_rect(Rect2(origin + Vector2(16, 22 + i * 7), Vector2(18 + i * 6, 2)), Color(0.62, 0.72, 0.76, 0.40 * flick))
	# 键盘
	draw_rect(Rect2(origin + Vector2(14, 58), Vector2(36, 8)), Color("#4a5563"))
	for i in 5:
		draw_rect(Rect2(origin + Vector2(16 + i * 7, 60), Vector2(5, 2)), Color("#6b7a91"))
	# 屏幕的冷光
	_ellipse(origin + Vector2(32, 32), 32, 26, Color(0.55, 0.68, 0.78, 0.04 * flick))



func _draw_wayhome() -> void:
	# 傍晚的天空：上暗下暖
	draw_rect(Rect2(0, 0, 480, 76), SKY_HIGH)
	for i in 5:
		draw_rect(Rect2(0, 36 + i * 8, 480, 8), Color(SKY_LOW, 0.15 + i * 0.08))
	draw_rect(Rect2(0, 64, 480, 12), Color("#5a4a46", 0.16))
	# 远处的楼（60%）
	draw_rect(Rect2(0, 24, 480, 52), Color("#2e2d38"))
	draw_rect(Rect2(0, 24, 480, 2), Color(BASE_SHADOW, 0.8))
	for col in 8:
		for row in 3:
			var lit := (col * 7 + row * 3) % 4 == 0
			var wx := 14 + col * 58
			var wy := 30 + row * 15
			draw_rect(Rect2(wx, wy, 10, 8), Color(WARM_LIGHT, 0.45) if lit else Color("#24232c"))
			if lit:
				_ellipse(Vector2(wx + 5, wy + 4), 10, 6, Color(WARM_LIGHT, 0.035))
	# 单元门与楼梯口
	draw_rect(Rect2(420, 34, 60, 42), WOOD_DARK)
	draw_rect(Rect2(424, 38, 52, 38), Color("#171a20"))
	draw_rect(Rect2(424, 38, 52, 1), IRON)
	draw_rect(Rect2(432, 44, 24, 8), Color(WARM_LIGHT, 0.35))
	draw_string(font, Vector2(424, 32), "3 单元", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, GRAY)
	# 家里的窗户（亮着 = 有人），压到顶栏以下
	draw_rect(Rect2(316, 26, 46, 26), WOOD_DARK)
	draw_rect(Rect2(319, 29, 40, 20), Color(WARM_LIGHT, 0.72 + 0.06 * sin(glow * 0.7)))
	draw_rect(Rect2(319, 29, 40, 1), WARM_LIGHT)
	draw_rect(Rect2(338, 29, 2, 20), WOOD_DARK)
	draw_rect(Rect2(319, 39, 40, 2), WOOD_DARK)
	_ellipse(Vector2(339, 46), 30, 12, Color(WARM_LIGHT, 0.05))
	# 路灯：灯头在顶栏下方
	draw_rect(Rect2(60, 30, 4, 46), IRON_DARK)
	draw_rect(Rect2(54, 28, 16, 3), IRON)
	draw_rect(Rect2(61, 31, 2, 2), IRON_DARK)
	draw_circle(Vector2(62, 34), 6.0, WARM_LIGHT)
	_ellipse(Vector2(62, 34), 18, 12, Color(WARM_LIGHT, 0.05))
	# 地面
	_asphalt(Rect2(0, 76, 480, 194), 7)
	draw_rect(Rect2(0, 76, 480, 3), Color(BASE_SHADOW, 0.5))
	for i in 16:
		draw_rect(Rect2(0, 269 - i, 480, 1), Color(BASE_SHADOW, 0.02 + i * 0.013))
	_light_pool(Vector2(62, 128), 52, 18)
	# 电线杆
	draw_rect(Rect2(236, 26, 8, 50), Color("#3a3028"))
	draw_rect(Rect2(228, 28, 24, 3), Color("#3a3028"))
	draw_line(Vector2(0, 26), Vector2(480, 32), Color(BASE_SHADOW, 0.7), 1.0)
	# 杂物堆（躲藏点）
	_contact(Vector2(113, 184), 34, 5, 0.6)
	draw_rect(Rect2(84, 156, 58, 28), WOOD_DARK)
	draw_rect(Rect2(84, 152, 58, 6), WOOD)
	draw_rect(Rect2(84, 152, 58, 1), WOOD_LIGHT)
	draw_rect(Rect2(92, 146, 18, 8), ACCENT_RED_DEEP)
	for i in 4:
		draw_rect(Rect2(88 + i * 13, 160, 10, 10), Color(BASE_SHADOW, 0.35))
	# 垃圾桶
	_contact(Vector2(205, 196), 11, 4, 0.55)
	draw_rect(Rect2(196, 172, 18, 22), IRON)
	draw_rect(Rect2(196, 172, 18, 1), IRON_LIGHT)
	draw_rect(Rect2(194, 169, 22, 4), IRON_DARK)
	# 电表箱（藏货点）
	_contact(Vector2(280, 189), 14, 4, 0.55)
	draw_rect(Rect2(268, 160, 24, 28), IRON)
	draw_rect(Rect2(268, 160, 24, 1), IRON_LIGHT)
	draw_rect(Rect2(271, 164, 18, 10), Color("#2a2d32"))
	draw_rect(Rect2(272, 165, 16, 8), Color("#3d444a"))
	draw_rect(Rect2(280, 176, 2, 6), BRASS)
	# 晾衣绳
	draw_line(Vector2(280, 60), Vector2(420, 54), Color(WHITE, 0.25), 1.0)
	draw_rect(Rect2(300, 58, 10, 14), Color(WHITE, 0.35))
	draw_rect(Rect2(340, 56, 8, 12), Color(TILE, 0.35))
	draw_rect(Rect2(380, 54, 12, 10), Color(ACCENT_RED, 0.28))
	# 出口
	draw_rect(Rect2(0, 100, 14, 88), Color(BASE_DEEP, 0.65))
	draw_string(font, Vector2(2, 96), "←网吧", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(GRAY, 0.6))
	# 妈妈
	if mom_present:
		if _mom_tex == null and ResourceLoader.exists("res://assets/sprites/mom_32.png"):
			_mom_tex = load("res://assets/sprites/mom_32.png")
		var feet := Vector2(452, 150)
		_contact(feet + Vector2(0, 0), 11, 3, 0.65)
		if _mom_tex != null:
			draw_texture(_mom_tex, feet + Vector2(-16, -32))
		else:
			draw_rect(Rect2(feet + Vector2(-6, -20), Vector2(12, 20)), ACCENT_RED)
			draw_rect(Rect2(feet + Vector2(-5, -28), Vector2(10, 9)), Color("#efb08c"))
			draw_rect(Rect2(feet + Vector2(-6, -30), Vector2(12, 4)), Color("#2b2a3e"))
		# 手里的菜
		draw_rect(Rect2(feet + Vector2(8, -14), Vector2(7, 9)), Color("#d8d2bd"))
		draw_rect(Rect2(feet + Vector2(8, -14), Vector2(7, 2)), Color("#4c5a50"))

