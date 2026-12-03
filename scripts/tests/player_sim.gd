extends SceneTree

## 主角四向走路的 headless 检查：素材切帧、朝向切换、循环顺序。

const Player := preload("res://scripts/player.gd")

var fails := 0
var player


func _initialize() -> void:
	player = Player.new()
	root.add_child(player)
	await process_frame

	_frames_loaded()
	_direction()
	_sequence()
	finish()


func _frames_loaded() -> void:
	for name in ["down", "left", "right", "up"]:
		ok("有 %s 方向" % name, player._frames.has(name))
		ok("%s 有 3 帧" % name, player._frames[name].size() == 3)
		var tex = player._frames[name][0]
		ok("%s 帧是 32px" % name, tex.get_width() == 32 and tex.get_height() == 32)


func _direction() -> void:
	ok("向下", player._pick_dir(Vector2(0, 1)) == "down")
	ok("向上", player._pick_dir(Vector2(0, -1)) == "up")
	ok("向右", player._pick_dir(Vector2(1, 0)) == "right")
	ok("向左", player._pick_dir(Vector2(-1, 0)) == "left")
	# 斜向时横向优先，避免上下抖动
	ok("右下算向右", player._pick_dir(Vector2(1, 0.6)) == "right")
	# 斜向时横向优先：左上 x=-0.6 小于 y=-1，按规则算向上
	ok("左上算向上", player._pick_dir(Vector2(-0.6, -1)) == "up")


func _sequence() -> void:
	ok("循环是 0,1,2,1", Player.WALK_SEQ == [0, 1, 2, 1])
	# 首尾必须能接上：最后一拍和第一拍用的不是同一张（否则脚会跳）
	ok("首尾不同帧", Player.WALK_SEQ[0] != Player.WALK_SEQ[Player.WALK_SEQ.size() - 1])


func ok(name: String, passed: bool) -> void:
	if passed:
		print("ok   " + name)
	else:
		fails += 1
		print("FAIL " + name)


func finish() -> void:
	if fails == 0:
		print("PLAYER SIM OK")
		quit(0)
	else:
		print("PLAYER SIM %d FAILED" % fails)
		quit(1)
