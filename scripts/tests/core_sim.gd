extends SceneTree

## headless 自检：痕迹与「一局的时钟/属性」。跑法：
## godot --headless --path . --script res://scripts/tests/core_sim.gd

const Game := preload("res://scripts/core/game.gd")
const Traces := preload("res://scripts/core/traces.gd")
const Shakedown := preload("res://scripts/core/shakedown.gd")

var failed := false


func _init() -> void:
	_clock_and_attrs()
	_traces()
	_shakedown()
	print("")
	if failed:
		print("CORE SIM FAILED")
		quit(1)
	else:
		print("CORE SIM OK")
		quit(0)


func _clock_and_attrs() -> void:
	var g = Game.new()

	check(g.minutes == 485, "起始时间 08:05")
	check(g.time_text() == "08:05", "时钟文本 08:05，实际 %s" % g.time_text())

	g.tick(2.0)
	check(g.minutes == 486, "现实 2 秒 = 游戏 1 分钟")
	check(g.time_text() == "08:06", "08:06，实际 %s" % g.time_text())

	g.hurt(30)
	check(g.hp == 70.0, "扣血 30，实际 %.0f" % g.hp)
	g.hp = 130.0
	g.heal(0.0)
	check(g.hp == 100.0, "血量上限 100")
	g.hurt(200.0)
	check(g.state == "caught", "血量归零要结算")
	check(g.reason != "", "结算要有原因")

	g.reset()
	g.add_money(5.0)
	check(g.spend(20.0) == false, "钱不够不能花")
	check(g.money == 17.0, "失败不扣钱，实际 %.0f" % g.money)
	check(g.spend(12.0), "钱够能花")
	check(g.money == 5.0, "花完剩 5，实际 %.0f" % g.money)

	g.reset()
	g.add_happy(80.0)
	check(g.happy == 100.0, "快乐上限 100")
	g.add_happy(-200.0)
	check(g.happy == 0.0, "快乐下限 0")

	g.reset()
	g.escape()
	check(g.state == "escaped", "逃出要结算")
	check(g.is_playing() == false, "结算后不再 playing")
	g.tick(10.0)
	check(g.minutes == 485, "结算后时钟停住")

	g.reset()
	g.advance_minutes(24)
	check(g.minutes == 509, "推进 24 分钟到 08:29")
	g.advance_minutes(1)
	check(g.state == "caught", "08:30 收铃要结算")

	# 放学这一局
	g.reset("street")
	check(g.minutes == 990 and g.time_text() == "16:30", "放学 16:30 出门")
	check(g.money == 5.0, "零花钱 5 块，实际 %.0f" % g.money)
	check(g.deadline_minute() == 1110, "18:30 是死线")

	var marks := []
	g.minute_passed.connect(func(m): marks.append(m))
	g.advance_minutes(3)
	check(marks.size() == 3 and marks[2] == 993, "每分钟发一次 minute_passed")

	g.happy_decay = 0.5
	g.add_happy(10.0)
	g.advance_minutes(4)
	check(absf(g.happy - 58.0) < 0.001, "在路上每分钟掉 0.5 快乐，实际 %.2f" % g.happy)
	g.happy_decay = 0.0

	g.reset("street")
	g.advance_minutes(1110 - 990)
	check(g.state == "caught", "18:30 没到家就是被抓")
	check(g.reason.contains("妈妈"), "理由要提到妈妈，实际 %s" % g.reason)

	g.reset("street")
	g.arrive_home("你推开了家门。")
	check(g.arrived_home and g.state == "escaped", "到家算撤出成功")


func _traces() -> void:
	var t = Traces.new()
	check(t.total() == 0, "起始没有痕迹")

	t.add("smoke")
	t.add("smoke")
	check(t.get_level("smoke") == 2, "烟味两级")
	check(t.has("smoke"), "有烟味")
	check(t.total() == 2, "总痕迹 2")

	for i in 10:
		t.add("smoke")
	check(t.get_level("smoke") == Traces.DEFS["smoke"]["max"], "烟味到上限就停，实际 %d" % t.get_level("smoke"))

	t.clear("smoke")
	check(t.get_level("smoke") == 2, "洗一次掉一级，实际 %d" % t.get_level("smoke"))
	t.clear("smoke")
	t.clear("smoke")
	check(not t.has("smoke"), "洗两次干净")

	t.add("coins")
	t.add("dirty")
	check(t.active() == ["coins", "dirty"], "按固定顺序列出，实际 %s" % str(t.active()))
	check(t.summary().contains("裤兜"), "摘要带痕迹名，实际 %s" % t.summary())

	t.add("loot")
	check(t.get_level("loot") == 1, "书包里有货")
	check(t.summary().contains("货"), "摘要带赃物，实际 %s" % t.summary())
	t.clear_all("loot")
	check(not t.has("loot"), "藏货后赃物消失")

	t.reset()
	check(t.total() == 0, "reset 清空")

	t.add("nonsense")
	check(t.total() == 0, "未知痕迹直接忽略")


func _shakedown() -> void:
	var pay: Dictionary = Shakedown.resolve("pay", {"money": 8.0, "hp": 100.0}, 0.0)
	check(pay["money"] == -3.0, "给钱扣 3 块")
	check(pay["happy"] == -10.0, "给钱掉 10 快乐")

	var broke: Dictionary = Shakedown.resolve("pay", {"money": 1.0, "hp": 100.0}, 0.0)
	check(broke["money"] == -1.0, "没钱就掏 1 块")
	check(broke["happy"] == -6.0, "掏不出 3 块更窝囊")

	var win: Dictionary = Shakedown.resolve("fight", {"money": 5.0, "hp": 100.0}, 0.0)
	check(win["money"] == 3.0 and win["happy"] == 5.0 and win["beaten"], "打赢得 3 块、涨快乐")
	check(win["suspicion"] == 1, "打架涨风声")

	var lose: Dictionary = Shakedown.resolve("fight", {"money": 5.0, "hp": 100.0}, 0.99)
	check(lose["hp"] == -15.0 and lose["money"] == -5.0, "打输掉 15 血、5 块")
	check(lose["suspicion"] == 1, "打输也涨风声")

	var weak: Dictionary = Shakedown.resolve("fight", {"money": 5.0, "hp": 20.0}, 0.0)
	check(weak["hp"] == 0.0 and weak["money"] == 0.0, "命不够打不动")
	check(Shakedown.available("fight", {"hp": 20.0}) == false, "命不够时动手不可选")

	var run_ok: Dictionary = Shakedown.resolve("run", {"money": 5.0, "hp": 100.0}, 0.0)
	check(run_ok["happy"] == 5.0 and run_ok["hp"] == 0.0, "跑掉了涨快乐")

	var run_bad: Dictionary = Shakedown.resolve("run", {"money": 5.0, "hp": 100.0}, 0.99)
	check(run_bad["hp"] == -8.0 and run_bad["money"] == -3.0, "没跑掉挨 8 血、丢 3 块")


func check(ok: bool, label: String) -> void:
	if ok:
		print("  ok  %s" % label)
	else:
		failed = true
		print("  FAIL %s" % label)
