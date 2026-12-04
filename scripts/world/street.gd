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
const ARCADE_WALL := Color("#332c31")
const ARCADE_FLOOR := Color("#3a333a")
const NET_WALL := Color("#31353c")
const NET_FLOOR := Color("#383b41")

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
			{"id": "jar", "at": Vector2(293, 198), "r": 30, "label": "花盆底下"},
			{"id": "trash", "at": Vector2(242, 198), "r": 28, "label": "翻垃圾桶找作业本"},
			{"id": "notice", "at": Vector2(196, 186), "r": 26, "label": "井盖边上的纸"},
			{"id": "climb", "at": Vector2(430, 216), "r": 34, "label": "翻矮墙抄近路"},
			{"id": "to_arcade", "at": Vector2(460, 140), "r": 34, "label": "去小霸王游戏厅", "to": "arcade", "side": "left", "cost": 3},
		],
	},
	"arcade": {
		"name": "小霸王游戏厅",
		"decay": 0.0,
		"spawn": {"left": Vector2(34, 150), "right": Vector2(436, 150), "climb": Vector2(430, 150)},
		"walls": [],
		"spots": [
			{"id": "arcade", "at": Vector2(158, 200), "r": 34, "label": "打一局街机 1 元"},
			{"id": "arcade", "at": Vector2(216, 200), "r": 34, "label": "打一局街机 1 元"},
			{"id": "claw", "at": Vector2(336, 206), "r": 32, "label": "抓娃娃 1 元"},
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
			{"id": "counter", "at": Vector2(120, 218), "r": 32, "label": "吧台买泡面 2 元"},
			{"id": "sofa", "at": Vector2(72, 220), "r": 30, "label": "摸沙发缝 3 分钟"},
			{"id": "classmate", "at": Vector2(152, 196), "r": 26, "label": "蹲在地上补作业的小胖"},
			{"id": "seat", "at": Vector2(196, 222), "r": 34, "label": "机位 · 交钱上机"},
			{"id": "seat", "at": Vector2(268, 222), "r": 34, "label": "机位 · 交钱上机"},
			{"id": "seat", "at": Vector2(340, 222), "r": 34, "label": "机位 · 交钱上机"},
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
			{"id": "clean", "at": Vector2(110, 202), "r": 32, "label": "在楼下收拾一下 3 分钟"},
			{"id": "stash", "at": Vector2(280, 200), "r": 30, "label": "藏货 2 分钟"},
			{"id": "door_home", "at": Vector2(452, 176), "r": 36, "label": "上楼回家"},
		],
	},
}

## 道具：at 是脚底位置，solid 是碰撞盒（世界坐标）。放进 y-sort 层，和主角按脚底排序。
const PROPS := {
	"alley": [
		{"tex": "planter", "at": Vector2(293, 182), "solid": Rect2(281, 157, 24, 25)},
		{"tex": "street_trash", "at": Vector2(242, 182), "solid": Rect2(230, 155, 24, 27)},
		{"tex": "street_bike", "at": Vector2(55, 182), "solid": Rect2(38, 164, 32, 16)},
		{"tex": "low_wall", "at": Vector2(430, 204)},
	],
	"arcade": [
		{"tex": "arcade_cabinet", "at": Vector2(152, 184), "solid": Rect2(132, 100, 40, 84)},
		{"tex": "arcade_cabinet", "at": Vector2(210, 184), "solid": Rect2(190, 100, 40, 84)},
		{"tex": "arcade_cabinet", "at": Vector2(268, 184), "solid": Rect2(248, 100, 40, 84)},
		{"tex": "claw_machine", "at": Vector2(336, 188), "solid": Rect2(304, 112, 64, 76)},
	],
	"netbar": [
		{"tex": "net_station", "at": Vector2(202, 210), "solid": Rect2(170, 174, 64, 36)},
		{"tex": "net_station", "at": Vector2(274, 210), "solid": Rect2(242, 174, 64, 36)},
		{"tex": "net_station", "at": Vector2(346, 210), "solid": Rect2(314, 174, 64, 36)},
		{"tex": "net_counter", "at": Vector2(92, 204), "solid": Rect2(44, 142, 96, 62)},
		{"tex": "net_sofa", "at": Vector2(92, 206), "solid": Rect2(56, 184, 72, 22)},
	],
	"wayhome": [
		{"tex": "clutter", "at": Vector2(113, 184), "solid": Rect2(84, 146, 58, 38)},
		{"tex": "street_trash", "at": Vector2(206, 194), "solid": Rect2(194, 167, 24, 27)},
		{"tex": "meter_box", "at": Vector2(280, 188), "solid": Rect2(268, 160, 24, 28)},
	],
}

var room_id := "alley"
var font: Font
var glow := 0.0
var hiding_here := false
var mom_present := false
var walls_root: Node2D
var world: Node2D
var tiles := {}
var sky_alley: Texture2D
var sky_dusk: Texture2D
var sign_arcade: Texture2D
var sign_netbar: Texture2D
var sign_notice: Texture2D
var glow_warm: Texture2D
var glow_cool: Texture2D

var _used := {}
var _prop_tex := {}
var _props: Array[Node2D] = []
var _hood_sprite: Sprite2D
var _mom_sprite: Sprite2D
var _glows: Array[Sprite2D] = []
var hood_present := false


func _ready() -> void:
	z_index = 0
	font = load("res://assets/fonts/ark12.ttf")
	if font == null:
		font = ThemeDB.fallback_font
	for name in ["asphalt", "brick", "arcade_floor", "net_floor"]:
		tiles[name] = _load_tiles(name)
	sky_alley = _load_tex("res://assets/backdrops/sky_alley.png")
	sky_dusk = _load_tex("res://assets/backdrops/sky_dusk.png")
	sign_arcade = _load_tex("res://assets/props/sign_arcade.png")
	sign_netbar = _load_tex("res://assets/props/sign_netbar.png")
	sign_notice = _load_tex("res://assets/props/sign_notice.png")
	glow_warm = _load_tex("res://assets/props/glow_warm.png")
	glow_cool = _load_tex("res://assets/props/glow_cool.png")
	walls_root = Node2D.new()
	add_child(walls_root)
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	_build_walls()
	_build_props()
	queue_redraw()


func _process(delta: float) -> void:
	glow = fmod(glow + delta * 1.7, TAU)
	if _hood_sprite != null:
		_hood_sprite.visible = hood_present
	if _mom_sprite != null:
		_mom_sprite.visible = mom_present
	for i in _glows.size():
		_glows[i].modulate.a = 0.26 + 0.20 * (0.5 + 0.5 * sin(glow * 2.1 + i * 1.9))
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
	_build_props()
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
	for d in PROPS.get(room_id, []):
		if d.has("solid"):
			add_wall(d["solid"])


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


func _load_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path)


func _load_tiles(name: String) -> Array:
	var out := []
	for i in 3:
		var path := "res://assets/tiles/%s_%d.png" % [name, i]
		if ResourceLoader.exists(path):
			out.append(load(path))
	return out


func _tile_rect(rect: Rect2, tileset: Array, size := 32, seed_base := 0, tile_h := -1) -> void:
	var n := tileset.size()
	if n == 0:
		return
	if tile_h <= 0:
		tile_h = size
	var ty := rect.position.y
	while ty < rect.position.y + rect.size.y:
		var tx := rect.position.x
		while tx < rect.position.x + rect.size.x:
			var pick := int(tx * 7 + ty * 13 + seed_base) % 10
			var idx := 0
			if n > 1 and pick >= 7:
				idx = 1
			if n > 2 and pick >= 9:
				idx = 2
			var tex: Texture2D = tileset[idx]
			var w := minf(size, rect.position.x + rect.size.x - tx)
			var h := minf(tile_h, rect.position.y + rect.size.y - ty)
			var tone := 0.985 + 0.03 * (float(int(tx * 31 + ty * 17 + seed_base) % 7) / 6.0)
			var mod := Color(tone, tone, tone, 1.0)
			if w == size and h == tile_h:
				draw_texture(tex, Vector2(tx, ty), mod)
			else:
				draw_texture_rect_region(tex, Rect2(tx, ty, w, h), Rect2(0, 0, w, h), mod)
			tx += size
		ty += tile_h


func _load_prop(name: String) -> Texture2D:
	var tex: Texture2D = _prop_tex.get(name)
	if tex == null:
		var path := "res://assets/props/%s.png" % name
		if not ResourceLoader.exists(path):
			return null
		tex = load(path)
		_prop_tex[name] = tex
	return tex


func _make_sprite(tex: Texture2D, feet: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
	s.position = feet
	world.add_child(s)
	return s


func _add_glow(tex: Texture2D, at: Vector2, offset: Vector2) -> void:
	var g := Sprite2D.new()
	g.texture = tex
	g.centered = false
	g.position = at
	g.offset = offset
	g.modulate = Color(1, 1, 1, 0.35)
	world.add_child(g)
	_props.append(g)
	_glows.append(g)


func _build_props() -> void:
	for p in _props:
		world.remove_child(p)
		p.queue_free()
	_props.clear()
	_hood_sprite = null
	_mom_sprite = null
	_glows.clear()
	for d in PROPS.get(room_id, []):
		var tex := _load_prop(d["tex"])
		if tex != null:
			_props.append(_make_sprite(tex, d["at"]))
	if room_id == "alley" and ResourceLoader.exists("res://assets/sprites/hood_32.png"):
		_hood_sprite = _make_sprite(load("res://assets/sprites/hood_32.png"), Vector2(374, 158))
		_hood_sprite.visible = hood_present
	elif room_id == "wayhome" and ResourceLoader.exists("res://assets/sprites/mom_32.png"):
		_mom_sprite = _make_sprite(load("res://assets/sprites/mom_32.png"), Vector2(452, 150))
		_mom_sprite.visible = mom_present
	if room_id == "arcade" and glow_warm != null:
		for i in 3:
			_add_glow(glow_warm, Vector2(152.0 + i * 58.0, 185), Vector2(-24, -71))
	elif room_id == "netbar" and glow_cool != null:
		for i in 3:
			_add_glow(glow_cool, Vector2(202.0 + i * 72.0, 211), Vector2(-24, -85))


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
	# 傍晚的天：抖动渐变贴图
	if sky_alley != null:
		draw_texture(sky_alley, Vector2.ZERO)
	# 对面的旧砖楼（60%）：砖墙瓦片
	_tile_rect(Rect2(0, 6, 480, 70), tiles["brick"], 64, 3, 24)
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
	# 路面（60% 沥青）：骨料瓦片
	_tile_rect(Rect2(0, 76, 480, 194), tiles["asphalt"], 32, 0)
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
	# 黄毛：人已经进了 y-sort 层，这里只留头顶标签
	if hood_present:
		draw_string(font, Vector2(358, 118), "黄毛", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(ACCENT_RED, 0.9))
	# 墙外网吧的暖光（10% 点睛，不用霓虹绿/紫）
	var pulse := 0.55 + 0.15 * sin(glow)
	draw_string(font, Vector2(394, 122), "红房子网吧", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(WARM_LIGHT, pulse))
	draw_rect(Rect2(396, 130, 68, 6), Color(WARM_LIGHT, 0.10 + 0.04 * sin(glow)))




func _draw_arcade() -> void:
	# 室内：暗暖灰，靠材质区分，不靠紫
	draw_rect(Rect2(0, 0, 480, 76), ARCADE_WALL)
	draw_rect(Rect2(0, 76, 480, 194), ARCADE_FLOOR)
	draw_rect(Rect2(0, 72, 480, 4), BASE_SHADOW)
	# 地面：地砖瓦片 + 墙脚影
	_tile_rect(Rect2(0, 76, 480, 194), tiles["arcade_floor"], 24, 0)
	draw_rect(Rect2(0, 76, 480, 4), Color(BASE_SHADOW, 0.6))
	# 招牌底板：贴图；字仍用像素字体画，保持清晰
	if sign_arcade != null:
		draw_texture(sign_arcade, Vector2(20, 34))
	draw_string(font, Vector2(30, 58), "小霸王", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(WARM_LIGHT, 0.92))
	draw_string(font, Vector2(118, 57), "游戏厅", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, BRASS)
	_ellipse(Vector2(146, 66), 118, 10, Color(WARM_LIGHT, 0.035))
	# 街机柜、娃娃机：贴图在 y-sort 层，这里不再画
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






func _draw_netbar() -> void:
	# 室内：冷灰蓝，靠材质分层
	draw_rect(Rect2(0, 0, 480, 76), NET_WALL)
	draw_rect(Rect2(0, 76, 480, 194), NET_FLOOR)
	draw_rect(Rect2(0, 72, 480, 4), BASE_SHADOW)
	# 地面：地砖瓦片
	_tile_rect(Rect2(0, 76, 480, 194), tiles["net_floor"], 24, 0)
	draw_rect(Rect2(0, 76, 480, 4), Color(BASE_SHADOW, 0.6))
	# 吊扇：挪到招牌左侧的空墙，别压在招牌上
	draw_line(Vector2(170, 24), Vector2(170, 42), IRON_DARK, 1.0)
	draw_circle(Vector2(170, 42), 3.0, IRON)
	var ang := glow * 0.8
	for i in 3:
		var a := ang + TAU * i / 3.0
		draw_line(Vector2(170, 42), Vector2(170 + cos(a) * 22, 42 + sin(a) * 5), Color(IRON_LIGHT, 0.75), 2.0)
	# 墙上的禁令牌（反讽）：旧纸和红章做成贴图
	if sign_notice != null:
		draw_texture(sign_notice, Vector2(34, 26))
	draw_string(font, Vector2(38, 41), "禁止未成年人入内", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, INK)
	# 招牌底板：贴图；红字仍用像素字体
	if sign_netbar != null:
		draw_texture(sign_netbar, Vector2(190, 34))
	draw_string(font, Vector2(200, 57), "红房子网吧", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(ACCENT_RED, 0.92))
	_ellipse(Vector2(263, 62), 70, 8, Color(ACCENT_RED, 0.06 + 0.02 * sin(glow)))
	# 机位桌、吧台：贴图在 y-sort 层，这里不再画
	# 吧台吊灯：暖色点睛，压住整个冷蓝室内
	draw_line(Vector2(92, 76), Vector2(92, 104), IRON_DARK, 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(80, 104), Vector2(104, 104), Vector2(99, 112), Vector2(85, 112)]), IRON_DARK)
	draw_rect(Rect2(85, 112, 14, 2), WARM_LIGHT)
	_light_pool(Vector2(92, 148), 46, 22, WARM_LIGHT, 0.03)
	# 沙发：贴图在 y-sort 层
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




func _draw_wayhome() -> void:
	# 傍晚的天空：抖动渐变贴图（下沿偏暖）
	if sky_dusk != null:
		draw_texture(sky_dusk, Vector2.ZERO)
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
	_tile_rect(Rect2(0, 76, 480, 194), tiles["asphalt"], 32, 7)
	draw_rect(Rect2(0, 76, 480, 3), Color(BASE_SHADOW, 0.5))
	for i in 16:
		draw_rect(Rect2(0, 269 - i, 480, 1), Color(BASE_SHADOW, 0.02 + i * 0.013))
	_light_pool(Vector2(62, 128), 52, 18)
	# 电线杆
	draw_rect(Rect2(236, 26, 8, 50), Color("#3a3028"))
	draw_rect(Rect2(228, 28, 24, 3), Color("#3a3028"))
	draw_line(Vector2(0, 26), Vector2(480, 32), Color(BASE_SHADOW, 0.7), 1.0)
	# 杂物堆、垃圾桶、电表箱：贴图在 y-sort 层
	# 晾衣绳
	draw_line(Vector2(280, 60), Vector2(420, 54), Color(WHITE, 0.25), 1.0)
	draw_rect(Rect2(300, 58, 10, 14), Color(WHITE, 0.35))
	draw_rect(Rect2(340, 56, 8, 12), Color(TILE, 0.35))
	draw_rect(Rect2(380, 54, 12, 10), Color(ACCENT_RED, 0.28))
	# 出口
	draw_rect(Rect2(0, 100, 14, 88), Color(BASE_DEEP, 0.65))
	draw_string(font, Vector2(2, 96), "←网吧", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(GRAY, 0.6))

