extends Node2D

## 早读后的教学楼一层：3/4 俯视。
##
## 空间模型：
##   - 北墙是正面（24–104），横幅、门、窗、墙裙都在这面上；
##   - 地面从 104 一直铺到屏幕底，走廊和厕所是同一块地；
##   - 物件和角色按「脚底 y」排序，靠下的挡住靠上的；
##   - 光从窗和顶灯来，所有影子往右下偏。

# ---------- 布局 ----------
const WALL_TOP := 24.0
const FLOOR_Y := 104.0
const FLOOR_BOTTOM := 270.0
const WALK_BOTTOM := 230.0
const HALL_L := 24.0
const HALL_R := 350.0
const WC_L := 362.0
const WC_R := 472.0
const HIDE_X := [384.0, 416.0, 448.0]
const HIDE_Y := 176.0
const GATE_Y0 := 140.0
const GATE_Y1 := 180.0

## 道具：at 是脚底位置。影子由 level 画，Sprite2D 由 school_run 建。
const PROPS := [
	{"name": "plant", "at": Vector2(38, 130)},
	{"name": "box", "at": Vector2(66, 128)},
	{"name": "bucket", "at": Vector2(250, 132)},
	{"name": "chairs", "at": Vector2(296, 138)},
	{"name": "backpack", "at": Vector2(40, 222)},
	{"name": "bench", "at": Vector2(80, 216)},
	{"name": "extinguisher", "at": Vector2(108, 212)},
	{"name": "dispenser", "at": Vector2(126, 220)},
	{"name": "wet_sign", "at": Vector2(152, 196)},
	{"name": "trash_can", "at": Vector2(324, 220)},
	{"name": "mop_bucket", "at": Vector2(378, 204)},
	{"name": "wet_sign", "at": Vector2(434, 206)},
]

# ---- 60% 主底色：暖灰水磨石 + 米白旧墙 ----
const BASE_DEEP := Color("#1a1612")
const BASE_SHADOW := Color("#1b2026")
const BASE_WALL := Color("#d9ceb4")
const BASE_WALL_LOW := Color("#b8ac92")
const BASE_FLOOR := Color("#9a8f7c")
const BASE_FLOOR_DARK := Color("#786e5d")

# ---- 30% 材质中色：旧木、瓷砖、铁、磨石 ----
const WOOD := Color("#6b4a34")
const WOOD_LIGHT := Color("#8a6547")
const WOOD_DARK := Color("#42301f")
const TILE := Color("#c2c8bc")
const TILE_LIGHT := Color("#d6dbcf")
const TILE_DARK := Color("#9aa296")
const IRON := Color("#5a615f")
const IRON_LIGHT := Color("#7c8481")
const IRON_DARK := Color("#3a403f")
const STONE := Color("#8d8371")
const GREEN := Color("#4b6b4a")
const GREEN_LIGHT := Color("#5d7f5a")
const GREEN_DARK := Color("#3a5539")

# ---- 10% 点睛 ----
const ACCENT_RED := Color("#a33b34")
const ACCENT_RED_DEEP := Color("#7a2622")
const BRASS := Color("#c9a35c")
const WARM_LIGHT := Color("#f0d9a8")
const WARM_GLOW := Color(0.94, 0.85, 0.66, 0.10)
const COLD_GLOW := Color(0.55, 0.68, 0.78, 0.09)

const INK := Color("#15181f")
const WHITE := Color("#e8e4d8")
const GRAY := Color("#9aa09a")

var font: Font
var hidden_stall := -1
var gate_glow := 0.0
var tiles := {}


func _ready() -> void:
	font = load("res://assets/fonts/ark12.ttf")
	if font == null:
		font = ThemeDB.fallback_font
	for name in ["floor", "tile", "wall", "wainscot"]:
		tiles[name] = _load_tiles(name)
	_build_walls()
	queue_redraw()


func _process(delta: float) -> void:
	gate_glow = fmod(gate_glow + delta * 1.6, TAU)
	queue_redraw()


func _build_walls() -> void:
	# 北墙整面
	add_wall(Rect2(0, 0, 480, FLOOR_Y))
	# 左墙：校门开口 140–180
	add_wall(Rect2(0, FLOOR_Y, HALL_L, GATE_Y0 - FLOOR_Y))
	add_wall(Rect2(0, GATE_Y1, HALL_L, FLOOR_BOTTOM - GATE_Y1))
	# 走廊 / 厕所隔墙：中间留门洞 150–196
	add_wall(Rect2(HALL_R, FLOOR_Y, WC_L - HALL_R, 46))
	add_wall(Rect2(HALL_R, 196, WC_L - HALL_R, FLOOR_BOTTOM - 196))
	# 屏幕下沿，挡住别走到对话栏里
	add_wall(Rect2(0, WALK_BOTTOM, 480, FLOOR_BOTTOM - WALK_BOTTOM))
	# 厕所隔间
	for i in 3:
		add_wall(Rect2(366 + i * 36, FLOOR_Y, 34, 38))
	# 洗手台
	add_wall(Rect2(366, 212, 104, 18))
	# 道具
	add_wall(Rect2(58, 202, 44, 14))     # 长椅
	add_wall(Rect2(118, 194, 16, 26))    # 饮水机
	add_wall(Rect2(316, 198, 16, 22))    # 垃圾桶
	add_wall(Rect2(28, 118, 20, 12))     # 绿植
	add_wall(Rect2(66, 114, 18, 14))     # 纸箱
	add_wall(Rect2(250, 118, 14, 14))    # 水桶
	add_wall(Rect2(296, 118, 22, 20))    # 摞起来的椅子
	add_wall(Rect2(152, 180, 14, 16))    # 小心地滑牌
	add_wall(Rect2(378, 190, 16, 14))    # 拖把桶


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
	add_child(body)


func hide_spot(index: int) -> Vector2:
	return Vector2(HIDE_X[index], HIDE_Y)


func nearest_hide(pos: Vector2) -> int:
	var best := -1
	var best_dist := 26.0
	for i in HIDE_X.size():
		var d := pos.distance_to(hide_spot(i))
		if d < best_dist:
			best_dist = d
			best = i
	return best


func is_in_toilet(pos: Vector2) -> bool:
	return pos.x > WC_L - 4.0


func is_at_gate(pos: Vector2) -> bool:
	return pos.x < 32.0 and pos.y > GATE_Y0 and pos.y < GATE_Y1


func set_hidden_stall(index: int) -> void:
	hidden_stall = index
	queue_redraw()


# ---------- 工具 ----------

## 接触阴影：脚下一圈压暗，靠叠加而不是模糊
func _contact(pos: Vector2, rx: float, ry: float, strength := 0.5) -> void:
	for i in 3:
		var f := 1.0 - i * 0.26
		var col := Color(0.06, 0.08, 0.11, strength * (0.30 - i * 0.07))
		_ellipse(pos, rx * f, ry * f, col)


func _ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)


## 投影：光从左上来，影子往右下拖。三层叠出软边
func _cast_shadow(foot: Vector2, rx: float, ry: float, lean := 7.0) -> void:
	for i in 3:
		var k := 1.0 + i * 0.18
		var ox := lean * (1.0 + i * 0.25)
		var pts := PackedVector2Array([
			foot + Vector2(-rx * k + ox, -ry * k),
			foot + Vector2(rx * k + ox, -ry * k),
			foot + Vector2(rx * k + ox + 2, ry * k + 2),
			foot + Vector2(-rx * k + ox + 2, ry * k + 2),
		])
		draw_colored_polygon(pts, Color(0.06, 0.08, 0.11, 0.13 - i * 0.035))


## 灯光落在地上：中心亮、边缘透明的径向渐变
func _light_pool(center: Vector2, rx: float, ry: float, tint: Color, strength: float) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	pts.append(center)
	cols.append(Color(tint, strength))
	for i in 21:
		var a := TAU * i / 20.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
		cols.append(Color(tint, 0.0))
	draw_polygon(pts, cols)


## 平铺瓦片：7 成干净、2 成中等、1 成带划痕
func _tile_rect(rect: Rect2, tileset: Array, size := 16, seed_base := 0) -> void:
	var n := tileset.size()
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
			var h := minf(size, rect.position.y + rect.size.y - ty)
			var tone := 0.97 + 0.06 * (float(int(tx * 31 + ty * 17 + seed_base) % 7) / 6.0)
			var mod := Color(tone, tone, tone, 1.0)
			if w == size and h == size:
				draw_texture(tex, Vector2(tx, ty), mod)
			else:
				draw_texture_rect_region(tex, Rect2(tx, ty, w, h), Rect2(0, 0, w, h), mod)
			tx += size
		ty += size


func _load_tiles(name: String) -> Array:
	var out := []
	for i in 3:
		var path := "res://assets/tiles/%s_%d.png" % [name, i]
		if ResourceLoader.exists(path):
			out.append(load(path))
	return out


var _props := {}


func _prop(name: String, at: Vector2) -> void:
	var tex: Texture2D = _props.get(name)
	if tex == null:
		var path := "res://assets/props/%s.png" % name
		if not ResourceLoader.exists(path):
			return
		tex = load(path)
		_props[name] = tex
	draw_texture(tex, at)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), BASE_DEEP)
	_draw_floor()
	_draw_north_wall()
	_draw_left_wall()
	_draw_partition()
	_draw_toilet()
	_draw_shadows()
	_draw_light()


# ---------- 地面 ----------

func _draw_floor() -> void:
	# 走廊：水磨石大板
	_tile_rect(Rect2(HALL_L, FLOOR_Y, WC_L - HALL_L, FLOOR_BOTTOM - FLOOR_Y), tiles["floor"], 32, 0)
	# 厕所：小白砖
	_tile_rect(Rect2(WC_L, FLOOR_Y, WC_R - WC_L, FLOOR_BOTTOM - FLOOR_Y), tiles["tile"], 16, 31)
	# 墙脚接触阴影
	for i in 8:
		draw_rect(Rect2(HALL_L, FLOOR_Y + i, WC_L - HALL_L, 1), Color(BASE_SHADOW, 0.42 - i * 0.05))
	for i in 6:
		draw_rect(Rect2(WC_L, FLOOR_Y + i, WC_R - WC_L, 1), Color(BASE_SHADOW, 0.38 - i * 0.06))
	# 左墙根的阴影
	for i in 6:
		draw_rect(Rect2(HALL_L + i, FLOOR_Y, 1, FLOOR_BOTTOM - FLOOR_Y), Color(BASE_SHADOW, 0.34 - i * 0.05))
	# 隔墙两侧
	for i in 5:
		draw_rect(Rect2(HALL_R - i - 1, FLOOR_Y, 1, FLOOR_BOTTOM - FLOOR_Y), Color(BASE_SHADOW, 0.30 - i * 0.05))
	# 地面修补过的几块，明度略不同
	for patch in [[70, 128, 34, 26], [200, 150, 30, 22], [268, 190, 40, 28], [128, 200, 26, 20]]:
		var r := Rect2(patch[0], patch[1], patch[2], patch[3])
		_light_pool(r.get_center(), r.size.x * 0.62, r.size.y * 0.62, BASE_FLOOR_DARK, 0.10)
	# 校门口透进来的一块暖光
	_ellipse(Vector2(34, 160), 26, 30, Color(WARM_LIGHT, 0.16))
	# 地面中间的整体光池，靠前和靠墙压暗
	_light_pool(Vector2(180, 168), 190, 78, WARM_LIGHT, 0.07)
	for i in 12:
		draw_rect(Rect2(HALL_L, FLOOR_BOTTOM - 1 - i, WC_L - HALL_L, 1), Color(BASE_SHADOW, 0.03 + i * 0.018))
	# 地上的纸屑
	draw_rect(Rect2(212, 176, 3, 2), Color(WHITE, 0.45))
	draw_rect(Rect2(268, 148, 2, 3), Color(TILE_LIGHT, 0.5))
	draw_rect(Rect2(120, 190, 8, 1), Color(BASE_FLOOR_DARK, 0.5))


# ---------- 北墙 ----------

func _draw_north_wall() -> void:
	_tile_rect(Rect2(0, WALL_TOP, 480, FLOOR_Y - WALL_TOP), tiles["wall"], 32, 7)
	# 墙顶：天花板压下来的暗边
	draw_rect(Rect2(0, WALL_TOP, 480, 3), Color(BASE_DEEP, 0.6))
	draw_rect(Rect2(0, WALL_TOP + 3, 480, 1), Color(WHITE, 0.18))
	# 墙面明暗：越靠下越脏，越靠上越暗
	for i in 14:
		draw_rect(Rect2(0, FLOOR_Y - 14 - i, 480, 1), Color(BASE_WALL_LOW, 0.05 + i * 0.012))
	for i in 10:
		draw_rect(Rect2(0, WALL_TOP + 4 + i, 480, 1), Color(BASE_SHADOW, 0.05 - i * 0.004))
	# 墙裙
	_tile_rect(Rect2(0, FLOOR_Y - 22, 480, 22), tiles["wainscot"], 32, 13)
	draw_rect(Rect2(0, FLOOR_Y - 22, 480, 2), Color("#7a9773"))
	draw_rect(Rect2(0, FLOOR_Y - 20, 480, 1), GREEN_DARK)
	draw_rect(Rect2(0, FLOOR_Y - 3, 480, 3), Color(BASE_SHADOW, 0.55))
	# 横幅
	draw_rect(Rect2(0, 34, 480, 12), ACCENT_RED)
	draw_rect(Rect2(0, 34, 480, 1), Color("#c0554b"))
	draw_rect(Rect2(0, 45, 480, 1), ACCENT_RED_DEEP)
	draw_string(font, Vector2(0, 44), "好好学习    天天向上", HORIZONTAL_ALIGNMENT_CENTER, 480, 10, Color("#e8cf9a"))
	draw_rect(Rect2(0, 46, 480, 3), Color(BASE_SHADOW, 0.35))
	# 教室门
	for i in 3:
		var dx := 56 + i * 74
		draw_rect(Rect2(dx - 4, 54, 44, 52), Color(BASE_SHADOW, 0.30))
		_prop("class_door", Vector2(dx - 2, 56))
		_prop("door_plate", Vector2(dx + 9, 52))
		draw_string(font, Vector2(dx + 10, 57), "%d班" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 6, INK)
	# 窗
	for x in [100, 176]:
		draw_rect(Rect2(x - 3, 50, 36, 32), Color(BASE_SHADOW, 0.28))
		_prop("window", Vector2(x - 2, 52))
	# 学习园地
	_prop("notice_board", Vector2(244, 48))
	draw_rect(Rect2(244, 80, 82, 2), Color(BASE_SHADOW, 0.45))
	# 钟 + 流动红旗
	_prop("clock", Vector2(222, 50))
	_prop("red_flag", Vector2(326, 50))
	# 厕所门牌
	_prop("toilet_sign", Vector2(366, 50))
	draw_string(font, Vector2(370, 59), "男厕所", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#d8d2bd"))
	_prop("red_flag", Vector2(429, 50))
	_prop("duty_roster", Vector2(186, 78))
	# 墙面装饰：海报、消防栓箱
	_prop("poster", Vector2(2, 48))
	_prop("poster", Vector2(344, 48))
	_prop("hose_cabinet", Vector2(446, 50))


# ---------- 左墙 / 校门 ----------

func _draw_left_wall() -> void:
	# 左侧外墙：石面 + 中间一个门洞
	draw_rect(Rect2(0, FLOOR_Y, HALL_L, FLOOR_BOTTOM - FLOOR_Y), STONE)
	for i in range(4):
		draw_rect(Rect2(2, FLOOR_Y + 6 + i * 18, HALL_L - 4, 1), Color(BASE_SHADOW, 0.35))
	draw_rect(Rect2(HALL_L - 2, FLOOR_Y, 2, FLOOR_BOTTOM - FLOOR_Y), Color(BASE_SHADOW, 0.55))
	# 门洞：外面的天光
	draw_rect(Rect2(0, GATE_Y0 - 3, HALL_L, GATE_Y1 - GATE_Y0 + 6), IRON_DARK)
	draw_rect(Rect2(1, GATE_Y0, HALL_L - 3, GATE_Y1 - GATE_Y0), Color("#c9a86a"))
	draw_rect(Rect2(1, GATE_Y0, HALL_L - 3, 4), WARM_LIGHT)
	# 竖向铁栅
	for x in [5, 11, 17]:
		draw_rect(Rect2(x, GATE_Y0, 2, GATE_Y1 - GATE_Y0), IRON_DARK)
	# 校牌
	_prop("school_sign", Vector2(26, 56))
	draw_string(font, Vector2(28, 66), "县二中", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, INK)
	# 出口提示
	var a := 0.35 + 0.15 * sin(gate_glow)
	draw_string(font, Vector2(30, 132), "出口", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(WARM_LIGHT, 0.85))
	draw_rect(Rect2(32, 136, 12, 2), Color(WARM_LIGHT, a))


# ---------- 隔墙 ----------

func _draw_partition() -> void:
	var x := HALL_R
	var w := WC_L - HALL_R
	# 上段
	draw_rect(Rect2(x, FLOOR_Y, w, 46), GREEN)
	draw_rect(Rect2(x, FLOOR_Y, 1, 46), GREEN_LIGHT)
	draw_rect(Rect2(x + w - 1, FLOOR_Y, 1, 46), GREEN_DARK)
	# 下段
	draw_rect(Rect2(x, 196, w, FLOOR_BOTTOM - 196), GREEN)
	draw_rect(Rect2(x, 196, 1, FLOOR_BOTTOM - 196), GREEN_LIGHT)
	draw_rect(Rect2(x + w - 1, 196, 1, FLOOR_BOTTOM - 196), GREEN_DARK)
	# 门洞顶：一点厚度
	draw_rect(Rect2(x, 150, w, 4), GREEN_DARK)
	draw_rect(Rect2(x, 192, w, 4), GREEN_DARK)


# ---------- 厕所内部 ----------

func _draw_toilet() -> void:
	# 隔间立柱：三间隔断，立柱落到门沿以下
	for i in 3:
		var px := 364.0 + i * 36.0
		draw_rect(Rect2(px, FLOOR_Y, 2, 72), GREEN_DARK)
		draw_rect(Rect2(px, FLOOR_Y, 1, 72), GREEN_LIGHT)
		draw_rect(Rect2(px + 2, FLOOR_Y, 1, 72), Color(BASE_SHADOW, 0.22))
	# 每间：蹲坑、门；空着的门虚掩，有人的门关严并亮红灯
	for i in 3:
		var x := 366.0 + i * 36.0
		_prop("toilet_stall", Vector2(x, FLOOR_Y))
		_prop("stall_door", Vector2(x, 146))
		if hidden_stall == i:
			# 有人：插销上方亮一块红牌，门关严
			draw_rect(Rect2(x + 25, 151, 6, 5), ACCENT_RED_DEEP)
			draw_rect(Rect2(x + 25, 151, 6, 3), ACCENT_RED)
			draw_rect(Rect2(x + 26, 152, 4, 1), Color(1.0, 0.88, 0.80, 0.7))
		else:
			# 门虚掩：右侧留一道暗缝
			draw_rect(Rect2(x + 30, 146, 4, 26), Color(BASE_SHADOW, 0.65))
	# 洗手台：白瓷砖立面 + 磨石台面，台盆和明装龙头在 sprite 里
	draw_rect(Rect2(366, 208, 104, 22), TILE)
	draw_rect(Rect2(366, 208, 104, 2), Color("#e9e5d7"))
	draw_rect(Rect2(366, 210, 104, 2), TILE_DARK)
	for row in 3:
		draw_rect(Rect2(366, 213 + row * 6, 104, 1), Color(BASE_SHADOW, 0.16))
	for col in 6:
		draw_rect(Rect2(366 + col * 17, 212, 1, 17), Color(BASE_SHADOW, 0.12))
	draw_rect(Rect2(366, 228, 104, 2), Color(BASE_SHADOW, 0.4))
	for i in 3:
		_prop("sink", Vector2(370 + i * 35, 200))
	# 肥皂
	draw_rect(Rect2(401, 207, 4, 2), Color("#e8e4d8"))
	draw_rect(Rect2(401, 207, 4, 1), Color("#f6f2e6"))
	# 地漏 + 水渍
	draw_rect(Rect2(412, 188, 8, 6), Color(BASE_SHADOW, 0.35))
	draw_rect(Rect2(413, 189, 6, 4), Color("#4a504c"))
	for i in 3:
		draw_rect(Rect2(414 + i * 2, 189, 1, 4), Color("#20241f"))
	_light_pool(Vector2(430, 198), 26, 9, BASE_SHADOW, 0.10)
	_light_pool(Vector2(392, 202), 14, 6, BASE_SHADOW, 0.08)


# ---------- 影子 ----------

func _draw_shadows() -> void:
	var sizes := {
		"plant": Vector2(10, 4),
		"backpack": Vector2(7, 3),
		"bench": Vector2(24, 5),
		"extinguisher": Vector2(4, 3),
		"dispenser": Vector2(9, 4),
		"trash_can": Vector2(8, 3),
		"box": Vector2(9, 4),
		"bucket": Vector2(7, 3),
		"chairs": Vector2(12, 4),
		"wet_sign": Vector2(7, 3),
		"mop_bucket": Vector2(7, 3),
	}
	for p in PROPS:
		var sz: Vector2 = sizes.get(p.name, Vector2(10, 4))
		_cast_shadow(p.at, sz.x, sz.y)
		_contact(p.at, sz.x * 0.9, sz.y * 0.8, 0.4)
	for i in 3:
		_cast_shadow(Vector2(383 + i * 36, 172), 16, 5, 5)
	# 拖把桶
	_cast_shadow(Vector2(346, 190), 7, 3, 4)


# ---------- 光 ----------

func _draw_light() -> void:
	# 环境压暗：整屏先降一档，光池才亮得出来
	draw_rect(Rect2(0, WALL_TOP, 480, FLOOR_BOTTOM - WALL_TOP), Color(0.09, 0.10, 0.14, 0.16))
	# 顶灯：挂在北墙上，光落到地面
	for x in [70, 158, 246, 334]:
		draw_rect(Rect2(x, WALL_TOP + 1, 22, 2), WARM_LIGHT)
		draw_rect(Rect2(x + 2, WALL_TOP + 3, 18, 3), Color(WARM_LIGHT, 0.28))
		_light_pool(Vector2(x + 11, 132), 40, 34, WARM_LIGHT, 0.16)
		_light_pool(Vector2(x + 11, 152), 26, 22, WARM_LIGHT, 0.11)
	# 窗光：从窗台斜着打到地上
	var beams := [[100, 176], [176, 252]]
	for b in beams:
		var x0: float = b[0]
		var pts := PackedVector2Array([
			Vector2(x0 - 2, 88), Vector2(x0 + 28, 88),
			Vector2(x0 + 78, FLOOR_BOTTOM), Vector2(x0 + 22, FLOOR_BOTTOM),
		])
		draw_colored_polygon(pts, Color(1.0, 0.88, 0.66, 0.055))
	# 厕所偏冷
	draw_rect(Rect2(WC_L, FLOOR_Y, WC_R - WC_L, 128), Color(COLD_GLOW))
	# 厕所整体压暗，别抢走廊的视线
	draw_rect(Rect2(WC_L, FLOOR_Y, WC_R - WC_L, FLOOR_BOTTOM - FLOOR_Y), Color(0.24, 0.30, 0.34, 0.34))
	# 冷白灯管：灰色灯架 + 白管 + 两端堵头，往下打一层冷光
	draw_rect(Rect2(390, 92, 64, 6), Color("#3c4441"))
	draw_rect(Rect2(390, 92, 64, 1), Color("#59625e"))
	draw_rect(Rect2(392, 94, 60, 2), Color("#e6efec"))
	draw_rect(Rect2(392, 94, 60, 1), Color("#ffffff"))
	draw_rect(Rect2(389, 93, 2, 4), Color("#2b302e"))
	draw_rect(Rect2(453, 93, 2, 4), Color("#2b302e"))
	_light_pool(Vector2(422, 150), 54, 46, Color(0.72, 0.82, 0.86), 0.10)
	# 厕所门槛
	draw_rect(Rect2(WC_L - 2, 150, WC_L + 2 - WC_L + 2, 46), Color(BASE_SHADOW, 0.28))
	# 厕所门口往走廊里淌出来的阴影
	for i in 10:
		draw_rect(Rect2(HALL_R - 30 + i, 150, 1, 46), Color(BASE_SHADOW, 0.10 - i * 0.01))
	# 地面的大块水渍：软边
	_light_pool(Vector2(250, 202), 46, 15, BASE_SHADOW, 0.10)
	_light_pool(Vector2(150, 152), 34, 12, BASE_SHADOW, 0.07)
	# 校门口的地垫
	_light_pool(Vector2(42, 160), 24, 18, BASE_SHADOW, 0.18)
	draw_rect(Rect2(26, 146, 32, 28), Color("#5e3a31"))
	draw_rect(Rect2(27, 147, 30, 26), Color("#6f453a"))
	for i in range(6):
		draw_rect(Rect2(29, 150 + i * 4, 26, 1), Color("#5e3a31"))
	# 走廊纵深：右端压暗
	for i in 8:
		draw_rect(Rect2(HALL_R - i * 6, FLOOR_Y, 6, FLOOR_BOTTOM - FLOOR_Y), Color(BASE_SHADOW, 0.02 + i * 0.018))
	# 全局暗角
	draw_rect(Rect2(0, 0, 480, 3), Color(BASE_DEEP, 0.5))
	draw_rect(Rect2(0, 267, 480, 3), Color(BASE_DEEP, 0.5))
	draw_rect(Rect2(0, 0, 3, 270), Color(BASE_DEEP, 0.5))
	draw_rect(Rect2(477, 0, 3, 270), Color(BASE_DEEP, 0.5))
