extends SceneTree

## 端到端：真开一个 StreetRun，把假按键塞进它的输入处理里，从头走到进家门。
## 这一步专门盯"点得动、算得对、判得清"，不靠肉眼。

const StreetRun := preload("res://scripts/scenes/street_run.gd")

const MOM_AT := 17 * 60 + 40

var run
var fails := 0
var step := 0
var wait := 0


func _initialize() -> void:
	run = StreetRun.new()
	root.add_child(run)


func _process(_delta: float) -> bool:
	if wait > 0:
		wait -= 1
		return false

	match step:
		0:
			ok("开局在 %s" % run.street.room_name(), run.street.room_id == "alley")
			ok("起始钱 5", int(run.game.money) == 5)
			_tap("jar")
		1:
			ok("花盆底下捡到 3 块", int(run.game.money) == 8)
			ok("捡钱不留痕迹", run.game.traces.total() == 0)
			_tap("notice")
		2:
			ok("拿到通知单", run.flags.has_notice)
			_tap("to_arcade")
		3:
			ok("黄毛堵住了去路", run.shakedown.active)
			ok("选择时人不能动", not run.player.can_move)
			run.hood_roll = 0.0
			run.shakedown.cursor = 2
			_key(KEY_E)
			wait = 1
			step += 1
		4:
			ok("甩掉了黄毛", not run.shakedown.active and run.flags.hood_done)
			ok("跑掉不丢钱", int(run.game.money) == 8)
			ok("跑掉涨快乐", run.game.happy > 53.0)
			ok("黄毛让开了", not run.street.hood_present)
			_tap("to_arcade")
		5:
			ok("进了游戏厅", run.street.room_id == "arcade")
			ok("路上花掉 3 分钟", run.game.minutes >= 16 * 60 + 33)
			_tap("to_netbar")
		6:
			ok("进了网吧", run.street.room_id == "netbar")
			_tap("seat")
		7:
			ok("上机扣了 1 块", int(run.game.money) == 7)
			ok("上机留下烟味", run.game.traces.has("smoke"))
			ok("上机换来快乐", run.game.happy > 55.0)
			_tap("wash")
		8:
			ok("洗掉了烟味", not run.game.traces.has("smoke"))
			_tap("sofa")
		9:
			ok("沙发缝摸到点卡", run.game.traces.has("loot"))
			ok("点卡也值一块", int(run.game.money) == 8)
			_tap("to_home")
		10:
			ok("到了楼道口", run.street.room_id == "wayhome")
			_tap("stash")
		11:
			ok("把点卡藏进电表箱", not run.game.traces.has("loot"))
			run.game.minutes = MOM_AT
			wait = 2
			step += 1
		12:
			ok("妈妈出场了", run.street.mom_present)
			_tap("door_home")
		13:
			ok("盘问开了", run.ask.active)
			ok("妈妈问第一句", run.ask.question()["id"] == "where")
			_choose()
		14:
			_choose()
		15:
			_choose()
		16:
			ok("盘问答完了", not run.ask.active)
			ok("妈妈信了", run.game.verdict_text.begins_with("蒙混过关"))
			ok("怀疑度没涨", run.game.suspicion <= 0)
			ok("进家门了", run.game.state == "escaped")
			ok("身上干净", run.game.traces.total() == 0)
			_finish()
	return false


func _tap(id: String) -> void:
	var spot: Dictionary = run.street.spot_by_id(id)
	if spot.is_empty():
		ok("找得到 %s" % id, false)
		_finish()
		return
	run.player.position = spot["at"]
	_key(KEY_E)
	wait = 1
	step += 1


func _choose() -> void:
	# 每次选第一个说得出口的
	for i in run.ask.options().size():
		run.ask.cursor = i
		if run.ask.available(run.ask.options()[i]):
			break
	_key(KEY_E)
	wait = 1
	step += 1


func _key(code: int) -> void:
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = code
	run._unhandled_input(ev)


func ok(name: String, passed: bool) -> void:
	if passed:
		print("ok   " + name)
	else:
		fails += 1
		print("FAIL " + name)


func _finish() -> void:
	if fails == 0:
		print("LOOP SIM OK")
		quit(0)
	else:
		print("LOOP SIM %d FAILED" % fails)
		quit(1)
