extends Node2D

## 早读那一段：教学楼一层，班主任巡逻，躲厕所，逃出校门。

const Game := preload("res://scripts/core/game.gd")
const Level := preload("res://scripts/level.gd")
const Player := preload("res://scripts/player.gd")
const Teacher := preload("res://scripts/teacher.gd")
const Hud := preload("res://scripts/hud.gd")

const CHECK_SECONDS := 3.0

signal finished(escaped: bool)

var game
var level
var world
var player
var teacher
var hud
var hud_layer: CanvasLayer

var checking := false
var check_timer := 0.0
var check_progress := 0.0
var dialogue := ""
var dialogue_timer := 0.0
var teacher_gone := false
var debug_freeze := false
var audio: Node

var _shot_path := ""
var _shot_after := 24
var _shot_frames := 0
var _stage := ""
var auto_mode := false
var auto_step := 0
var auto_done := false
var auto_end_timer := 0.0
var settled := false
var _emitted := false


func _ready() -> void:
	game = Game.new()

	level = Level.new()
	add_child(level)

	# 3/4：角色和道具按脚底 y 排序，靠下的挡住靠上的
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	_add_props()

	player = Player.new()
	player.position = Vector2(316, 168)
	world.add_child(player)

	audio = get_node_or_null("/root/Audio")

	teacher = Teacher.new()
	teacher.position = Vector2(188, 168)
	world.add_child(teacher)
	teacher.setup(player, level)
	teacher.player_caught.connect(_on_teacher_caught)
	teacher.check_started.connect(_on_check_started)
	teacher.left_school.connect(_on_teacher_left)

	hud_layer = CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)
	hud = Hud.new()
	hud.size = Vector2(480, 270)
	hud.setup(game, player, teacher)
	hud_layer.add_child(hud)

	_parse_args()
	_apply_stage()
	hud.queue_redraw()


func _process(delta: float) -> void:
	if auto_done:
		auto_end_timer -= delta
		if auto_end_timer <= 0.0:
			get_tree().quit(0)
		return

	if not debug_freeze:
		if auto_mode:
			_auto_tick()
		if game.is_playing():
			game.tick(delta)
		if game.is_playing():
			_tick_check(delta)
			_update_objective()
			if level.is_at_gate(player.position):
				game.escape()
			if not game.is_playing():
				_finish_run()

	if dialogue_timer > 0.0:
		dialogue_timer -= delta
		if dialogue_timer <= 0.0 and not checking:
			dialogue = ""

	hud.dialogue = dialogue
	hud.hold_progress = check_progress
	hud.queue_redraw()
	_maybe_shot()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if checking:
		if event.keycode in [KEY_A, KEY_D, KEY_W, KEY_S, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_SHIFT, KEY_CTRL, KEY_E]:
			_fail_check()
		return
	if event.keycode == KEY_E:
		_toggle_hide()
	elif event.keycode == KEY_R and not game.is_playing():
		get_tree().reload_current_scene()
	elif event.keycode == KEY_ESCAPE:
		get_tree().quit()


func _toggle_hide() -> void:
	if not game.is_playing():
		return
	if player.hiding:
		player.leave_hide()
		level.set_hidden_stall(-1)
		_sfx("door", -10.0)
		hud.toast("你从隔间里出来了。")
		return
	var index: int = level.nearest_hide(player.position)
	if index >= 0:
		player.hide_at(level.hide_spot(index))
		level.set_hidden_stall(index)
		game.advance_minutes(1)
		_sfx("heartbeat", -8.0)
		hud.toast("你躲进了隔间。别出声。")
	else:
		hud.toast("附近没有能躲的地方。")


func _tick_check(delta: float) -> void:
	if not checking:
		return
	check_timer -= delta
	check_progress = clampf(1.0 - check_timer / CHECK_SECONDS, 0.0, 1.0)
	if check_timer <= 0.0:
		checking = false
		check_progress = 0.0
		dialogue = "……没人。她走了。"
		dialogue_timer = 1.8
		hud.toast("李老师的脚步远了。", 2.0)
		teacher.finish_check()


func _fail_check() -> void:
	checking = false
	check_progress = 0.0
	dialogue = ""
	game.fail_run("你动了一下，隔间门被拉开了。")
	_finish_run()


func _on_check_started() -> void:
	checking = true
	_sfx("knock", -6.0)
	check_timer = CHECK_SECONDS
	check_progress = 0.0
	dialogue = "班主任：里面有人吗？"
	hud.queue_redraw()


func _on_teacher_caught(reason: String) -> void:
	_sfx("caught", -4.0)
	_shake()
	checking = false
	check_progress = 0.0
	dialogue = ""
	game.fail_run(reason)
	_finish_run()


func _on_teacher_left() -> void:
	teacher_gone = true
	_sfx("door", -8.0)
	hud.toast("李老师走了。快跑！", 2.5)


func _sfx(name: String, volume_db := 0.0) -> void:
	if audio != null:
		audio.play(name, volume_db)


func _shake() -> void:
	var tw := create_tween()
	for i in 5:
		tw.tween_property(self, "position", Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)), 0.045)
	tw.tween_property(self, "position", Vector2.ZERO, 0.08)


func _finish_run() -> void:
	checking = false
	check_progress = 0.0
	player.can_move = false
	if teacher != null and is_instance_valid(teacher):
		teacher.set_physics_process(false)
	if not settled:
		settled = true
		if game.state == "caught":
			game.hurt(15.0)
			game.add_happy(-20.0)
			game.spend(5.0)
		elif game.state == "escaped":
			game.add_happy(10.0)
	hud.queue_redraw()
	if game.state == "escaped" and not auto_mode and not _emitted:
		_emitted = true
		var timer := Timer.new()
		timer.wait_time = 2.2
		timer.one_shot = true
		add_child(timer)
		timer.timeout.connect(func() -> void: finished.emit(true))
		timer.start()


func _update_objective() -> void:
	if teacher_gone:
		hud.objective = "跑到校门口"
	elif checking:
		hud.objective = "屏住呼吸，别动"
	elif player.hiding:
		hud.objective = "别出声，等李老师走"
	else:
		hud.objective = "躲进厕所，等李老师过去"

	if checking:
		hud.hint = "现在别按任何键"
	elif player.hiding:
		hud.hint = "按 E 出来 · 等外面安静"
	elif level.nearest_hide(player.position) >= 0:
		hud.hint = "按 E 躲进隔间"
	else:
		hud.hint = "WASD 移动 · Shift 跑"


func _auto_tick() -> void:
	if not game.is_playing():
		if not auto_done:
			auto_done = true
			auto_end_timer = 0.8
			print("AUTO %s · %s · %s" % [game.state, game.reason, game.time_text()])
		return
	if auto_step == 0:
		if player.auto_step_to(level.hide_spot(1)):
			_toggle_hide()
			auto_step = 1
	elif auto_step == 1:
		if teacher_gone:
			_toggle_hide()
			auto_step = 2
	elif auto_step == 2:
		player.auto_step_to(Vector2(18, 160))


func _add_props() -> void:
	for p in Level.PROPS:
		var path := "res://assets/props/%s.png" % p.name
		if not ResourceLoader.exists(path):
			continue
		var s := Sprite2D.new()
		s.texture = load(path)
		s.centered = false
		s.offset = Vector2(-s.texture.get_width() * 0.5, -s.texture.get_height())
		s.position = p.at
		world.add_child(s)


func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_path = arg.trim_prefix("--shot=")
		elif arg.begins_with("--frames="):
			_shot_after = int(arg.trim_prefix("--frames="))
		elif arg.begins_with("--stage="):
			_stage = arg.trim_prefix("--stage=")


func _apply_stage() -> void:
	if _stage == "":
		return
	if _stage == "auto":
		auto_mode = true
		return
	debug_freeze = true
	match _stage:
		"hidden":
			player.hide_at(level.hide_spot(1))
			level.set_hidden_stall(1)
			teacher.position = Vector2(338, 168)
			teacher.set_physics_process(false)
			game.minutes = 492
			hud.objective = "别出声，等李老师走"
			hud.hint = "E 出来 · 等外面安静"
			hud.toast("你躲进了隔间。别出声。", 99.0)
		"check":
			player.hide_at(level.hide_spot(1))
			level.set_hidden_stall(1)
			teacher.position = Vector2(366, 168)
			teacher.state = teacher.State.CHECK
			teacher.set_physics_process(false)
			game.minutes = 493
			checking = true
			check_timer = CHECK_SECONDS * 0.5
			check_progress = 0.5
			dialogue = "班主任：里面有人吗？"
			hud.objective = "屏住呼吸，别动"
			hud.hint = "现在别按任何键"
		"caught":
			player.position = Vector2(250, 168)
			teacher.position = Vector2(234, 168)
			game.minutes = 496
			game.fail_run("班主任：大花，你给我站住！")
			_finish_run()
		"escaped":
			player.position = Vector2(62, 160)
			game.minutes = 501
			game.escape()
			_finish_run()
		"start":
			pass


func _maybe_shot() -> void:
	if _shot_path == "":
		return
	_shot_frames += 1
	if _shot_frames == _shot_after:
		RenderingServer.frame_post_draw.connect(_save_shot, CONNECT_ONE_SHOT)


func _save_shot() -> void:
	var image := get_viewport().get_texture().get_image()
	image.save_png(_shot_path)
	print("SHOT %s %dx%d" % [_shot_path, image.get_width(), image.get_height()])
	get_tree().quit()
