extends SceneTree

## headless 自检：口供与盘问判定。跑法：
## godot --headless --path . --script res://scripts/tests/verdict_sim.gd

const Alibi := preload("res://scripts/core/alibi.gd")
const Verdict := preload("res://scripts/core/verdict.gd")
const Traces := preload("res://scripts/core/traces.gd")

var failed := false


func _init() -> void:
	_availability()
	_judge()

	print("")
	if failed:
		print("VERDICT SIM FAILED")
		quit(1)
	else:
		print("VERDICT SIM OK")
		quit(0)


func ctx(has_book := true, has_notice := false, friend_help := false) -> Dictionary:
	return {
		"has_book": has_book,
		"has_notice": has_notice,
		"friend_help": friend_help,
		"traces": Traces.new(),
	}


func _availability() -> void:
	var c := ctx(false, false, false)
	check(Alibi.available("homework", c) == false, "没作业本不能说写作业")
	check(Alibi.why_not("homework", c).contains("作业本"), "灰掉的选项要说明原因，实际 %s" % Alibi.why_not("homework", c))
	check(Alibi.available("homework", ctx(true)) , "有作业本可以说写作业")
	check(Alibi.available("makeup", ctx(true, false)) == false, "没通知单不能说补课")
	check(Alibi.available("makeup", ctx(true, true)), "有通知单能说补课")
	check(Alibi.available("friend_home", ctx(true, false, false)) == false, "李强不帮你圆就说不去他家")
	check(Alibi.available("silent", c), "不吭声永远可选")


func _judge() -> void:
	# 一、干净、有作业本：完美过关
	var r = Verdict.judge({"where": "homework", "who": "alone", "why": "traffic"}, ctx(true))
	check(r.count == 0, "干净+写作业，0 破绽，实际 %d %s" % [r.count, str(r.breaks)])
	check(r.suspicion == -1, "过关要降怀疑，实际 %d" % r.suspicion)
	check(r.happy > 0.0, "过关涨一点快乐")

	# 二、一身烟味还说写作业
	var c := ctx(true)
	c.traces.add("smoke", 2)
	r = Verdict.judge({"where": "homework", "who": "alone", "why": "traffic"}, c)
	check(r.count >= 1, "烟味拆穿写作业，实际 %d" % r.count)
	check(_mentions(r.breaks, "烟味"), "破绽里要写清是烟味")

	# 三、三句自相矛盾
	r = Verdict.judge({"where": "makeup", "who": "alone", "why": "traffic"}, ctx(true, true))
	check(_mentions(r.breaks, "自相矛盾"), "补课+一个人算矛盾")

	# 四、答非所问：打球却说老师拖堂
	r = Verdict.judge({"where": "ball", "who": "classmate", "why": "teacher"}, ctx(true))
	check(_mentions(r.breaks, "对不上"), "打球跟拖堂对不上")

	# 五、帮李强搬东西，但说就我一个
	r = Verdict.judge({"where": "ball", "who": "alone", "why": "helped"}, ctx(true, false, true))
	check(_mentions(r.breaks, "对不上"), "一个人帮谁搬东西")

	# 六、兜里叮当响说打球
	c = ctx(true)
	c.traces.add("coins")
	r = Verdict.judge({"where": "ball", "who": "classmate", "why": "forgot"}, c)
	check(_mentions(r.breaks, "叮当"), "游戏币能拆穿打球")

	# 六点五、书包里的点卡：不管怎么说都会被翻出来
	c = ctx(true)
	c.traces.add("loot")
	r = Verdict.judge({"where": "homework", "who": "alone", "why": "traffic"}, c)
	check(_mentions(r.breaks, "点卡"), "书包里的点卡会被翻出来")

	# 七、全沉默
	r = Verdict.judge({}, ctx(true))
	check(r.count == 0, "沉默不算破绽")
	check(r.silent == 3, "沉默三句，实际 %d" % r.silent)
	check(r.suspicion == 2, "沉默最多加 2 怀疑，实际 %d" % r.suspicion)

	# 八、露大馅：扣钱扣血
	c = ctx(true)
	c.traces.add("smoke", 3)
	r = Verdict.judge({"where": "homework", "who": "liqiang", "why": "teacher"}, c)
	check(r.count >= 3, "一堆破绽，实际 %d" % r.count)
	check(r.suspicion == 3 and r.money == 2 and r.hp > 0.0, "露馅要扣钱扣血")

	# 九、补课是真挡箭牌
	r = Verdict.judge({"where": "makeup", "who": "classmate", "why": "teacher"}, ctx(true, true))
	check(r.count == 0, "补课+同学+拖堂，完全自洽，实际 %s" % str(r.breaks))
	check(r.title == "蒙混过关", "标题对，实际 %s" % r.title)


func _mentions(list: Array, needle: String) -> bool:
	for item in list:
		if str(item).contains(needle):
			return true
	return false


func check(ok: bool, label: String) -> void:
	if ok:
		print("  ok  %s" % label)
	else:
		failed = true
		print("  FAIL %s" % label)
