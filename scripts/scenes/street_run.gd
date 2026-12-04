extends Node2D

## 放学后那一段：后巷 → 游戏厅 → 网吧 → 楼道口。搜刮、留痕迹、赶在妈妈发火前回家。

const Game := preload("res://scripts/core/game.gd")
const Traces := preload("res://scripts/core/traces.gd")
const Verdict := preload("res://scripts/core/verdict.gd")
const ShakedownCore := preload("res://scripts/core/shakedown.gd")
const ShakedownUI := preload("res://scripts/ui/shakedown.gd")
const Street := preload("res://scripts/world/street.gd")
const Player := preload("res://scripts/player.gd")
const Hud := preload("res://scripts/hud.gd")
const Ask := preload("res://scripts/ui/interrogation.gd")

const MOM_AT := 17 * 60 + 40
const MOM_LINE := "妈妈提着菜站在楼梯口。"

var game
var street
var player
var hud
var hud_layer
var ask
var shakedown
var audio: Node
var fade: ColorRect

var dialogue := ""
var dialogue_timer := 0.0
var settled := false
var flags := {"has_book": false, "has_notice": false, "friend_help": false, "hood_done": false, "hood_beaten": false}
var hood_roll := -1.0
var _seat_uses := 0
var _arcade_uses := 0
var _claw_uses := 0

var _shot_path := ""
var _shot_after := 24
var _shot_frames := 0
var _stage := ""
var auto_mode := false
var auto_done := false
var auto_end_timer := 0.0
var _auto_stage := 0
var _auto_wait := 0.0


func _ready() -> void:
	game = Game.new()
	game.reset("street")
	game.traces = Traces.new()

	street = Street.new()
	add_child(street)
	street.spot_used.connect(_on_spot)
	street.room_entered.connect(_on_room)

	player = Player.new()
	player.position = street.spawn_at("left")
	street.world.add_child(player)

	hud_layer = CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)
	hud = Hud.new()
	hud.size = Vector2(480, 270)
	hud.setup(game, player, null)
	hud_layer.add_child(hud)

	ask = Ask.new()
	hud.ask = ask
	shakedown = ShakedownUI.new()
	hud.shakedown = shakedown
	street.hood_present = true

	audio = get_node_or_null("/root/Audio")
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 20
	add_child(fade_layer)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.position = Vector2.ZERO
	fade.size = Vector2(480, 270)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(fade)

	_parse_args()
	_apply_stage()
	if _stage == "" and not auto_mode:
		_fade_in(0.45)
	hud.toast("放学了。六点半之前得进家门。", 3.5)
	hud.queue_redraw()


func _sfx(name: String, volume_db := 0.0) -> void:
	if audio != null:
		audio.play(name, volume_db)


func _fade_in(duration := 0.28) -> void:
	if fade == null or _stage != "" or auto_mode:
		return
	fade.color = Color(0, 0, 0, 1)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, duration)


func _process(delta: float) -> void:
	if auto_done:
		auto_end_timer -= delta
		if auto_end_timer <= 0.0:
			get_tree().quit(0)
		return

	if auto_mode:
		_auto_tick()

	game.happy_decay = street.decay()

	var was_playing: bool = game.is_playing()
	if was_playing and not ask.active and not shakedown.active:
		game.tick(delta)

	if was_playing and not game.is_playing() and not ask.active and not shakedown.active:
		_finish_run()

	# 妈妈出场
	var mom_now: bool = game.minutes >= MOM_AT
	if mom_now != street.mom_present:
		street.mom_present = mom_now
		if mom_now and street.room_id == "wayhome":
			_say(MOM_LINE, 3.0)

	if dialogue_timer > 0.0:
		dialogue_timer -= delta
		if dialogue_timer <= 0.0:
			dialogue = ""

	_update_objective()
	hud.dialogue = dialogue
	hud.queue_redraw()
	_maybe_shot()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return

	if shakedown.active:
		match event.keycode:
			KEY_W, KEY_UP:
				shakedown.move(-1)
				_sfx("blip", -14.0)
			KEY_S, KEY_DOWN:
				shakedown.move(1)
				_sfx("blip", -14.0)
			KEY_1, KEY_2, KEY_3:
				shakedown.cursor = clampi(event.keycode - KEY_1, 0, shakedown.options().size() - 1)
			KEY_E, KEY_ENTER, KEY_SPACE:
				var choice: String = shakedown.confirm()
				if choice != "":
					_sfx("confirm", -10.0)
					_resolve_shakedown(choice)
				else:
					_sfx("wrong", -10.0)
		return

	if ask.active:
		match event.keycode:
			KEY_W, KEY_UP:
				ask.move(-1)
				_sfx("blip", -14.0)
			KEY_S, KEY_DOWN:
				ask.move(1)
				_sfx("blip", -14.0)
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				ask.cursor = clampi(event.keycode - KEY_1, 0, ask.options().size() - 1)
			KEY_E, KEY_ENTER, KEY_SPACE:
				if not ask.selectable():
					_sfx("wrong", -10.0)
					_say("这话你说不出口。", 1.6)
				elif ask.confirm():
					_sfx("confirm", -10.0)
					if not ask.active:
						_resolve_ask()
					else:
						_say(ask.spoken_text(), 1.4)
		return

	if event.keycode == KEY_E:
		_interact()
	elif event.keycode == KEY_R and not game.is_playing():
		get_tree().reload_current_scene()
	elif event.keycode == KEY_ESCAPE:
		get_tree().quit()


# ---------------------------------------------------------------- 交互

func _interact() -> void:
	if not game.is_playing() or shakedown.active:
		return
	var spot: Dictionary = street.nearest_spot(player.position)
	if spot.is_empty():
		_say("这儿没什么可看的。", 1.2)
		return
	street.spot_used.emit(str(spot["id"]), spot)


func _on_spot(id: String, spot: Dictionary) -> void:
	if not game.is_playing():
		return

	# 第一次去游戏厅，黄毛堵在路口
	if id == "to_arcade" and not flags.hood_done:
		_start_shakedown()
		return

	match id:
		"jar":
			if _once("jar"):
				game.add_money(3)
				_sfx("coin", -6.0)
				_say("花盆底下压着三块钱。捡了。", 2.4)
		"trash":
			if _once("trash"):
				_time(3)
				game.traces.add("dirty")
				flags.has_book = true
				_sfx("pickup", -8.0)
				_say("从垃圾桶里翻出一本还算干净的作业本。值。", 2.8)
			else:
				_say("翻过了，底下全是菜叶。", 1.6)
		"notice":
			if _once("notice"):
				_time(1)
				flags.has_notice = true
				_sfx("pickup", -8.0)
				_say("一张补课通知单，日期还能看清。揣兜里。", 2.8)
			else:
				_say("纸都湿了。", 1.2)
		"climb":
			_time(int(spot.get("cost", 4)))
			_sfx("door", -8.0)
			game.hurt(5)
			_say("翻过矮墙，裤腿蹭了一道灰。省了五分钟。", 2.4)
			_go(spot)
		"arcade":
			_play_arcade()
		"claw":
			_play_claw()
		"counter":
			if game.spend(2):
				_time(6)
				game.heal(8)
				game.add_happy(4)
				_sfx("coin", -8.0)
				game.traces.add("oil")
				_say("泡面加个蛋。汤都喝了。", 2.4)
			else:
				_say("兜里没钱了。", 1.4)
		"sofa":
			if _once("sofa"):
				_time(3)
				game.add_money(1)
				_sfx("pickup", -6.0)
				game.traces.add("loot")
				_say("沙发缝里摸出一张点卡，还有一块钱。塞进书包。", 2.8)
			else:
				_say("沙发缝里只剩瓜子壳。", 1.6)
		"classmate":
			if flags.friend_help:
				_say("小胖：哥，我就说你去打针了。", 1.8)
			elif game.spend(2):
				_time(5)
				flags.friend_help = true
				_sfx("coin", -8.0)
				game.add_happy(3)
				_say("给小胖买了包辣条。他答应帮你圆谎。", 3.0)
			else:
				_say("小胖头都没抬：两块钱，不然我不认识你。", 2.4)
		"seat":
			_boot_pc()
		"wash":
			_time(2)
			_sfx("wash", -8.0)
			var cleaned := _wash()
			if cleaned:
				_say("水龙头底下搓了一把。", 2.0)
			else:
				_say("洗了也没用，身上还是那股味儿。", 2.2)
		"clean":
			_time(3)
			_sfx("wash", -8.0)
			var cleaned2 := _wash()
			if cleaned2:
				_say("在楼下的黑暗里拍干净衣服，把硬币塞进鞋垫。", 2.8)
			else:
				_say("收拾了半天，好像也没干净多少。", 2.2)
		"stash":
			_time(2)
			_sfx("stash", -6.0)
			if game.traces.has("loot"):
				game.traces.clear_all("loot")
				_say("把点卡塞进电表箱，用鞋盒挡住。妈妈翻书包也找不到。", 3.0)
			elif game.traces.has("coins"):
				game.traces.clear_all("coins")
				_say("把兜里的硬币塞进电表箱。走路终于不响了。", 2.6)
			else:
				_say("电表箱里只有灰。", 1.4)
		"door_home":
			_sfx("door", -8.0)
			_go_home()
		_:
			if spot.has("to"):
				_time(int(spot.get("cost", 3)))
				_sfx("door", -8.0)
				_go(spot)


func _play_arcade() -> void:
	if not game.spend(1):
		_say("一块钱都没有了。", 1.4)
		return
	_arcade_uses += 1
	_sfx("arcade", -8.0)
	_time(10)
	var gain := maxf(2.0, 7.0 - _arcade_uses * 1.5)
	game.add_happy(gain)
	game.hurt(2)
	game.traces.add("coins")
	var lines := [
		"《三国战记》一条命打到第三关。手都抖了。",
		"投第三个币的时候，背后有人催。",
		"屏幕亮得眼睛发酸。再一局就走。",
	]
	_say(lines[mini(_arcade_uses - 1, lines.size() - 1)], 2.6)


func _play_claw() -> void:
	if not game.spend(1):
		_say("一块钱都没有了。", 1.4)
		return
	_claw_uses += 1
	_sfx("claw", -8.0)
	_time(4)
	game.traces.add("coins")
	if _claw_uses % 3 == 0:
		game.add_happy(8)
		_say("爪子终于夹住了那只兔子！塞进书包。", 2.8)
	else:
		game.add_happy(2)
		_say("爪子松了。又松了。", 1.8)


func _boot_pc() -> void:
	if not game.spend(1):
		_say("上网一小时两块。你只有 %d 块。" % int(game.money), 2.2)
		return
	_seat_uses += 1
	_sfx("confirm", -8.0)
	_time(15)
	var gain := maxf(3.0, 10.0 - _seat_uses * 2.5)
	game.add_happy(gain)
	game.hurt(3)
	game.traces.add("smoke")
	if _seat_uses >= 2:
		game.traces.add("dark")
	var lines := [
		"开机、拨号、QQ 头像亮起来。整个世界安静了。",
		"再玩十分钟。真的就十分钟。",
		"网管在旁边喊：谁还没交钱？",
	]
	_say(lines[mini(_seat_uses - 1, lines.size() - 1)], 2.8)


func _wash() -> bool:
	if game.traces.get_level("smoke") > 0:
		game.traces.clear("smoke")
		return true
	if game.traces.get_level("oil") > 0:
		game.traces.clear("oil")
		return true
	if game.traces.get_level("dirty") > 0:
		game.traces.clear("dirty")
		return true
	if game.traces.get_level("hair") > 0:
		game.traces.clear("hair")
		return true
	return false


func _start_shakedown() -> void:
	_sfx("caught", -12.0)
	if shakedown.active:
		return
	player.can_move = false
	player.auto_dir = Vector2.ZERO
	street.hood_present = true
	dialogue = ""
	dialogue_timer = 0.0
	shakedown.start({"money": game.money, "hp": game.hp})


func _resolve_shakedown(choice: String) -> void:
	var roll := hood_roll if hood_roll >= 0.0 else randf()
	var res: Dictionary = ShakedownCore.resolve(choice, shakedown.ctx, roll)
	game.add_money(float(res["money"]))
	if float(res["hp"]) < 0.0:
		game.hurt(-float(res["hp"]))
	game.add_happy(float(res["happy"]))
	game.add_suspicion(int(res["suspicion"]))
	flags.hood_done = true
	flags.hood_beaten = bool(res["beaten"])
	street.hood_present = false
	player.can_move = true
	_say("%s：%s" % [res["title"], res["text"]], 3.2)


func _go(spot: Dictionary) -> void:
	if not spot.has("to"):
		return
	var to := str(spot["to"])
	var side := str(spot.get("side", "left"))
	street.enter(to, side)
	player.position = street.spawn_at(side)
	player.auto_dir = Vector2.ZERO
	_say(street.room_name() + "。", 1.4)


func _go_home() -> void:
	if not street.mom_present:
		game.arrive_home("你趁妈妈还没回来，溜进了自己屋。")
		_finish_run()
		return
	_say(MOM_LINE, 2.0)
	ask.start(_ask_ctx())


func _ask_ctx() -> Dictionary:
	return {
		"has_book": flags.has_book,
		"has_notice": flags.has_notice,
		"friend_help": flags.friend_help,
		"traces": game.traces,
		"late": game.minutes >= 18 * 60,
	}


func _resolve_ask() -> void:
	var res: Dictionary = Verdict.judge(ask.answers, ask.ctx)
	game.add_suspicion(int(res["suspicion"]))
	game.add_happy(float(res["happy"]))
	if float(res["hp"]) > 0.0:
		game.hurt(float(res["hp"]))
	if int(res["money"]) > 0:
		game.spend(float(res["money"]))
	game.verdict_text = "%s：%s" % [res["title"], res["text"]]
	player.can_move = false
	game.arrive_home()
	_finish_run()


func _finish_run() -> void:
	if settled:
		return
	settled = true
	player.can_move = false
	if game.state == "caught":
		game.hurt(8.0)
		game.add_happy(-12.0)
	hud.queue_redraw()


func _once(key: String) -> bool:
	if street.is_used(key):
		return false
	street.mark_used(key)
	return true


func _time(minutes: int) -> void:
	if minutes > 0:
		game.advance_minutes(minutes)


func _say(text: String, secs := 2.2) -> void:
	dialogue = text
	dialogue_timer = secs


func _on_room(_id: String) -> void:
	street.hood_present = _id == "alley" and not flags.hood_done
	_sfx("door", -8.0)
	_fade_in()
	hud.toast(street.room_name(), 1.6)


func _update_objective() -> void:
	if shakedown != null and shakedown.active:
		hud.objective = "黄毛堵住了去路"
		hud.hint = "↑↓ 选 · E 决定"
		return
	if ask.active:
		hud.objective = "把话说明白"
		hud.hint = "↑↓ 选 · E 说"
		return
	if not game.is_playing():
		return
	var left: int = game.deadline_minute() - game.minutes
	hud.objective = "回家 · 还剩 %d 分钟" % maxi(left, 0)

	var loot := []
	if flags.has_book:
		loot.append("作业本")
	if flags.has_notice:
		loot.append("通知单")
	if flags.friend_help:
		loot.append("小胖")
	if not loot.is_empty():
		hud.objective += "   拿着：" + " ".join(loot)

	if street.room_id == "wayhome" and street.mom_present:
		hud.objective = "妈妈在门口。上楼说话。"
		hud.hint = "E 上楼回家"
		return
	var near: Dictionary = street.nearest_spot(player.position)
	if not near.is_empty():
		hud.hint = "E · " + str(near["label"])
	elif game.traces.has("loot"):
		hud.hint = "书包里有货 · 去楼道电表箱藏"
	elif game.traces.total() >= 6:
		hud.hint = "身上味儿太重了 · 找地方洗"
	else:
		hud.hint = "WASD 走 · Shift 跑 · E 交互"


# ---------------------------------------------------------------- 调试 / 截图 / 自动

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
	match _stage:
		"arcade":
			street.enter("arcade", "left")
			player.position = Vector2(158, 200)
			game.minutes = 17 * 60 + 5
		"netbar":
			street.enter("netbar", "left")
			player.position = Vector2(196, 222)
			game.minutes = 17 * 60 + 20
		"home":
			street.enter("wayhome", "left")
			player.position = Vector2(452, 176)
			game.minutes = 17 * 60 + 55
			street.mom_present = true
			game.traces.add("smoke")
			game.traces.add("coins")
		"ask":
			_apply_stage_home_ask()
		"result":
			game.traces.add("smoke")
			game.traces.add("coins")
			flags.has_notice = true
			game.verdict_text = "露馅了：妈妈一把拉开你的书包。"
			game.add_suspicion(2)
			game.minutes = 18 * 60 + 12
			game.arrive_home()
			_finish_run()


func _apply_stage_home_ask() -> void:
	street.enter("wayhome", "left")
	player.position = street.spawn_at("left") + Vector2(280, 0)
	game.minutes = 17 * 60 + 55
	street.mom_present = true
	game.traces.add("smoke")
	flags.has_notice = true
	ask.start(_ask_ctx())


func _auto_tick() -> void:
	if not game.is_playing():
		_end_auto()
		return
	_auto_wait += get_process_delta_time()

	match _auto_stage:
		0:
			if _walk_to_spot("jar"):
				_on_spot("jar", street.spot_by_id("jar"))
				_next(1)
		1:
			if _walk_to_spot("notice"):
				_on_spot("notice", street.spot_by_id("notice"))
				_next(2)
		2:
			if _walk_to_spot("to_arcade"):
				_on_spot("to_arcade", street.spot_by_id("to_arcade"))
				if shakedown.active:
					hood_roll = 0.0
					shakedown.cursor = 2
					_resolve_shakedown("run")
					_on_spot("to_arcade", street.spot_by_id("to_arcade"))
				_next(3)
		3:
			if _walk_to_spot("to_netbar"):
				_on_spot("to_netbar", street.spot_by_id("to_netbar"))
				_next(4)
		4:
			if _walk_to_spot("seat"):
				_on_spot("seat", street.spot_by_id("seat"))
				_next(5)
		5:
			if game.minutes >= 18 * 60 - 8 or game.money < 1:
				_next(6)
			elif _walk_to_spot("seat"):
				_on_spot("seat", street.spot_by_id("seat"))
				_auto_wait = 0.0
		6:
			if _walk_to_spot("to_home"):
				_on_spot("to_home", street.spot_by_id("to_home"))
				_next(7)
		7:
			if street.room_id == "wayhome" and street.mom_present and not ask.active:
				_on_spot("door_home", street.spot_by_id("door_home"))
				_next(8)
			elif _auto_wait > 30.0:
				game.minutes = MOM_AT
				street.mom_present = true
				_next(8)
		8:
			if not ask.active:
				_next(9)
			else:
				_auto_answer()


func _next(stage: int) -> void:
	_auto_stage = stage
	_auto_wait = 0.0
	player.auto_dir = Vector2.ZERO


func _walk_to_spot(id: String) -> bool:
	var spot: Dictionary = street.spot_by_id(id)
	if spot.is_empty():
		return false
	var target: Vector2 = spot["at"]
	if _auto_wait > 9.0:
		player.position = target
		return true
	return player.auto_step_to(target)


func _auto_answer() -> void:
	for i in ask.options().size():
		ask.cursor = i
		if ask.selectable():
			break
	if ask.confirm() and not ask.active:
		_resolve_ask()
		_next(9)


func _end_auto() -> void:
	if auto_done:
		return
	auto_done = true
	auto_end_timer = 0.8
	print("AUTO %s · %s · %s · 钱 %d 快乐 %d 怀疑 %d" % [game.state, game.reason, game.time_text(), int(game.money), int(game.happy), game.suspicion])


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
