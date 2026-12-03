extends Control

## 局内 HUD：时间、三条属性、目标、提示、盘问对话、结算。

const INK := Color("#1a1c2c")
const RED := Color("#b13e53")
const ORANGE := Color("#ef7d57")
const YELLOW := Color("#ffcd75")
const GREEN := Color("#38b764")
const CYAN := Color("#73eff7")
const WHITE := Color("#f4f4f4")
const GRAY := Color("#94b0c2")
const DARK := Color("#333c57")

const ShakedownCore := preload("res://scripts/core/shakedown.gd")

var game
var player
var teacher
var ask
var shakedown
var font: Font
var objective := "躲进厕所，等李老师过去"
var hint := "WASD · Shift · E"
var dialogue := ""
var hold_progress := 0.0
var toast_text := ""
var toast_timer := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = load("res://assets/fonts/ark12.ttf")
	if font == null:
		font = ThemeDB.fallback_font


func setup(g, p, t) -> void:
	game = g
	player = p
	teacher = t


func toast(text: String, seconds := 2.0) -> void:
	toast_text = text
	toast_timer = seconds
	queue_redraw()


func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer = maxf(0.0, toast_timer - delta)
		if toast_timer == 0.0:
			toast_text = ""
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	_draw_top()
	if not game.is_playing():
		_draw_result()
		return
	_draw_alert()
	_draw_traces()
	if shakedown != null and shakedown.active:
		_draw_shakedown()
		_draw_bottom()
		return
	if ask != null and ask.active:
		_draw_ask()
		_draw_toast()
		return
	_draw_bottom()
	_draw_dialogue()
	_draw_toast()


func _draw_top() -> void:
	draw_rect(Rect2(0, 0, 480, 24), Color(0.04, 0.05, 0.08, 0.86))
	draw_rect(Rect2(0, 24, 480, 1), Color(0.35, 0.40, 0.50, 0.45))
	draw_string(font, Vector2(8, 16), game.time_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, WHITE)
	draw_string(font, Vector2(50, 16), "周三", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GRAY)
	draw_string(font, Vector2(92, 16), game.run_name(), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(GRAY, 0.75))

	_draw_heart(Vector2(246, 8))
	draw_string(font, Vector2(257, 16), "%d" % int(game.hp), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, _stat_color(game.hp, 30.0))
	_draw_coin(Vector2(310, 8))
	draw_string(font, Vector2(321, 16), "%d" % int(game.money), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, YELLOW)
	_draw_smile(Vector2(374, 8))
	draw_string(font, Vector2(385, 16), "%d" % int(game.happy), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, _stat_color(game.happy, 25.0))

	if teacher != null and is_instance_valid(teacher) and teacher.detection > 0.35:
		draw_string(font, Vector2(178, 17), "被看见了", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, RED)


func _draw_alert() -> void:
	if teacher == null or not is_instance_valid(teacher):
		return
	var d: float = teacher.detection
	if d <= 0.12:
		return
	var col := Color(RED, 0.10 + d * 0.20)
	draw_rect(Rect2(0, 25, 480, 2), col)
	draw_rect(Rect2(0, 243, 480, 2), col)
	draw_rect(Rect2(0, 25, 2, 218), col)
	draw_rect(Rect2(478, 25, 2, 218), col)


func _draw_bottom() -> void:
	draw_rect(Rect2(0, 246, 480, 24), Color(0.04, 0.05, 0.08, 0.86))
	draw_rect(Rect2(0, 246, 480, 1), Color(0.35, 0.40, 0.50, 0.35))
	draw_string(font, Vector2(8, 261), "目标：" + objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, YELLOW)
	var hint_col := GRAY if game.is_playing() else Color(GRAY, 0.4)
	var hint_w := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string(font, Vector2(472 - hint_w, 261), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, hint_col)


func _draw_dialogue() -> void:
	if dialogue == "":
		return
	draw_rect(Rect2(60, 176, 360, 62), Color(0.03, 0.035, 0.05, 0.94))
	draw_rect(Rect2(60, 176, 360, 1), GRAY)
	draw_rect(Rect2(60, 237, 360, 1), GRAY)
	draw_rect(Rect2(60, 176, 1, 62), GRAY)
	draw_rect(Rect2(419, 176, 1, 62), GRAY)
	draw_string(font, Vector2(74, 198), _clip_text(dialogue, 12, 336.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, WHITE)
	if hold_progress > 0.0:
		draw_string(font, Vector2(74, 215), "屏住呼吸，别动", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, GRAY)
		draw_rect(Rect2(74, 221, 310, 6), Color(WHITE, 0.12))
		draw_rect(Rect2(74, 221, 310 * clampf(hold_progress, 0.0, 1.0), 6), CYAN)


func _draw_toast() -> void:
	if toast_text == "" or (ask != null and ask.active):
		return
	var text := _clip_text(toast_text, 11, 420.0)
	var w := 28.0 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var x := (480.0 - w) * 0.5
	var y := 206.0
	draw_rect(Rect2(x, y, w, 20), Color(0.03, 0.035, 0.05, 0.88))
	draw_rect(Rect2(x, y, w, 1), Color(YELLOW, 0.5))
	draw_string(font, Vector2(x + 14, y + 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, WHITE)


func _draw_result() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(0.015, 0.02, 0.03, 0.92))
	draw_rect(Rect2(52, 50, 376, 172), Color(0.04, 0.05, 0.07, 0.97))
	draw_rect(Rect2(52, 50, 376, 1), GRAY)
	draw_rect(Rect2(52, 221, 376, 1), GRAY)
	draw_rect(Rect2(52, 50, 1, 172), GRAY)
	draw_rect(Rect2(427, 50, 1, 172), GRAY)
	var escaped: bool = game.state == "escaped"
	var street: bool = game.run_id == "street"
	var title := "跑出去了" if escaped else "被逮住了"
	if street:
		title = "你到家了" if escaped else "没进得了门"
	var col := YELLOW if escaped else RED
	draw_string(font, Vector2(72, 86), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, col)
	draw_string(font, Vector2(72, 110), game.reason, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, WHITE)
	draw_string(font, Vector2(72, 132), "命 %d    钱 %d    快乐 %d" % [int(game.hp), int(game.money), int(game.happy)], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GRAY)
	if game.traces != null and game.traces.total() > 0:
		draw_string(font, Vector2(72, 148), _clip_text("身上：" + game.traces.summary(), 9, 336.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(ORANGE, 0.8))
	if game.verdict_text != "":
		draw_string(font, Vector2(72, 168), _clip_text(game.verdict_text, 11, 336.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, WHITE)
	if street:
		draw_string(font, Vector2(72, 190), "妈妈的脸色：" + game.suspicion_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(GRAY, 0.85))
	draw_string(font, Vector2(72, 210), "按 R 再来一次", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, CYAN)


func _draw_traces() -> void:
	if game.traces == null or game.traces.total() == 0:
		return
	# 右上角痕迹条：避开场景里的「3 单元」招牌，宽度收紧
	# 痕迹条：右下角、底栏之上。各场景的上半屏都有招牌和窗，这里始终是空的
	var text := _clip_text("身上：" + game.traces.summary(), 9, 300.0)
	var w := 14.0 + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var x := 480.0 - w - 6.0
	draw_rect(Rect2(x, 196, w, 14), Color(0.03, 0.035, 0.05, 0.86))
	draw_rect(Rect2(x, 196, w, 1), Color(ORANGE, 0.35))
	draw_string(font, Vector2(x + 7, 199), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(ORANGE, 0.92))


func _draw_shakedown() -> void:
	var box := Rect2(40, 112, 400, 134)
	draw_rect(box, Color(0.02, 0.025, 0.035, 0.95))
	draw_rect(box, Color(RED, 0.8), false, 1.0)
	draw_string(font, Vector2(52, 132), ShakedownCore.TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, WHITE)

	var opts: Array = shakedown.options()
	for i in opts.size():
		var y := 152 + i * 18
		var id := str(opts[i])
		var on: bool = i == shakedown.cursor
		var usable: bool = shakedown.available(id)
		var col := WHITE if usable else Color(GRAY, 0.35)
		if on:
			draw_rect(Rect2(44, y - 11, 392, 15), Color(1, 0.8, 0.46, 0.12))
			draw_string(font, Vector2(48, y), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, YELLOW)
		draw_string(font, Vector2(58, y), "%d  %s" % [i + 1, shakedown.label(id)], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col if on else Color(col, 0.8))
		if not usable:
			draw_string(font, Vector2(250, y), shakedown.reason_for(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(RED, 0.7))

	draw_string(font, Vector2(52, 238), "↑↓ 选 · E 决定", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(GRAY, 0.6))


func _draw_ask() -> void:
	var box := Rect2(14, 120, 452, 126)
	draw_rect(box, Color(0.02, 0.025, 0.035, 0.95))
	draw_rect(box, GRAY, false, 1.0)
	draw_string(font, Vector2(26, 138), "妈妈：" + ask.question_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, WHITE)
	draw_string(font, Vector2(376, 139), ask.progress_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(GRAY, 0.7))

	var spoken: String = ask.spoken_text()
	if spoken != "":
		draw_string(font, Vector2(300, 138), _clip_text(spoken, 8, 72.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(GRAY, 0.5))

	var opts: Array = ask.options()
	for i in opts.size():
		var y := 156 + i * 15
		var id := str(opts[i])
		var on: bool = i == ask.cursor
		var usable: bool = ask.available(id)
		var col := WHITE if usable else Color(GRAY, 0.35)
		if on:
			draw_rect(Rect2(24, y - 10, 400, 13), Color(1, 0.8, 0.46, 0.12))
			draw_string(font, Vector2(26, y), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, YELLOW)
		draw_string(font, Vector2(38, y), "%d  %s" % [i + 1, ask.label(id)], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col if on else Color(col, 0.8))
		if not usable:
			draw_string(font, Vector2(232, y), ask.reason_for(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(RED, 0.6))

	draw_string(font, Vector2(26, 238), "↑↓ 选 · E 说出口 · 说错了收不回来", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(GRAY, 0.6))


## 一行放不下就截断加省略号，别糊出对话框
func _clip_text(text: String, size: int, max_w: float) -> String:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= max_w:
		return text
	var out := text
	while out.length() > 1 and font.get_string_size(out + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w:
		out = out.substr(0, out.length() - 1)
	return out + "…"


func _stat_color(value: float, low: float) -> Color:
	return RED if value < low else WHITE


func _draw_heart(pos: Vector2) -> void:
	draw_rect(Rect2(pos + Vector2(1, 1), Vector2(2, 2)), RED)
	draw_rect(Rect2(pos + Vector2(5, 1), Vector2(2, 2)), RED)
	draw_rect(Rect2(pos + Vector2(0, 2), Vector2(8, 2)), RED)
	draw_rect(Rect2(pos + Vector2(1, 4), Vector2(6, 1)), RED)
	draw_rect(Rect2(pos + Vector2(2, 5), Vector2(4, 1)), RED)
	draw_rect(Rect2(pos + Vector2(3, 6), Vector2(2, 1)), RED)


func _draw_coin(pos: Vector2) -> void:
	draw_rect(Rect2(pos + Vector2(2, 0), Vector2(4, 1)), YELLOW)
	draw_rect(Rect2(pos + Vector2(1, 1), Vector2(6, 6)), YELLOW)
	draw_rect(Rect2(pos + Vector2(2, 7), Vector2(4, 1)), YELLOW)
	draw_rect(Rect2(pos + Vector2(4, 2), Vector2(1, 4)), ORANGE)
	draw_rect(Rect2(pos + Vector2(3, 3), Vector2(3, 1)), ORANGE)


func _draw_smile(pos: Vector2) -> void:
	draw_rect(Rect2(pos + Vector2(1, 0), Vector2(6, 1)), YELLOW)
	draw_rect(Rect2(pos + Vector2(0, 1), Vector2(8, 5)), YELLOW)
	draw_rect(Rect2(pos + Vector2(1, 6), Vector2(6, 1)), YELLOW)
	draw_rect(Rect2(pos + Vector2(2, 2), Vector2(1, 2)), INK)
	draw_rect(Rect2(pos + Vector2(5, 2), Vector2(1, 2)), INK)
	draw_rect(Rect2(pos + Vector2(2, 5), Vector2(4, 1)), INK)
