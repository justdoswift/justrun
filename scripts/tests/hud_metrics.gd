extends SceneTree

## HUD 文字排版体检：所有会被画到屏幕上的字，按实际的字号和起点量一遍，
## 越界就报错。改文案忘了收紧长度时，这个测试会先叫。

const Alibi := preload("res://scripts/core/alibi.gd")
const Traces := preload("res://scripts/core/traces.gd")
const Shakedown := preload("res://scripts/core/shakedown.gd")
const Street := preload("res://scripts/world/street.gd")

var font: Font
var fails: Array[String] = []
var checks := 0


func _initialize() -> void:
	font = load("res://assets/fonts/ark12.ttf")
	if font == null:
		print("FAIL 字体缺失")
		quit(1)
		return

	# 盘问面板：问句 x=26 size=12 到 x=352（右边要留给 "1/3"）
	for q in Alibi.QUESTIONS:
		_fit("问句 " + q["id"], "妈妈：" + str(q["ask"]), 12, 26, 352)

	# 选项：x=38 size=11，右边留给"说不出口"的原因（x=232）
	for id in Alibi.OPTIONS:
		_fit("选项 " + id, "5  " + Alibi.option_text(id), 11, 38, 230)
	for hint in Alibi.REQUIRE_HINT:
		_fit("原因 " + str(hint), str(Alibi.REQUIRE_HINT[hint]), 9, 232, 462)

	# 黄毛劫道面板
	_fit("黄毛标题", Shakedown.TITLE, 12, 52, 428)
	for id in Shakedown.OPTIONS:
		_fit("黄毛选项 " + str(id), "1  " + Shakedown.label(str(id)), 11, 58, 250)
	_fit("黄毛原因", Shakedown.reason_for("fight", {"hp": 20.0}), 9, 250, 428)
	_fit("黄毛提示", "↑↓ 选 · E 决定", 9, 52, 428)

	# 痕迹条：右上角，从 x=480-w 起
	var t := Traces.new()
	for id in t.DEFS:
		t.level[id] = t.DEFS[id]["max"]
	_fit("痕迹满格", t.summary(), 9, 6, 468)

	# 结果面板：判词 x=72 size=11，右边界 415
	var sample := {
		"where": "makeup", "who": "classmate", "why": "teacher",
	}
	var cases := [
		{"where": "homework", "who": "alone", "why": "forgot"},
		{"where": "ball", "who": "liqiang", "why": "traffic"},
		{"where": "friend_home", "who": "classmate", "why": "helped"},
		{"where": "makeup", "who": "alone", "why": "teacher"},
		{"where": "silent", "who": "silent", "why": "silent"},
		sample,
	]
	var Verdict := preload("res://scripts/core/verdict.gd")
	for answers in cases:
		var res: Dictionary = Verdict.judge(answers, {"traces": t})
		_fit("判词 " + str(res["title"]), "%s：%s" % [res["title"], res["text"]], 11, 72, 415)

	# 目标栏、提示栏
	for line in ["回家（还有 88 分钟）", "妈妈在门口。上楼说话。", "把话说明白", "躲进厕所，等李老师过去", "黄毛堵住了去路"]:
		_fit("目标", "目标：" + line, 11, 8, 320)
	for line in ["WASD 走 · Shift 跑 · E 交互", "身上味儿太重了 · E 交互 · 找地方洗", "拿着：作业本 通知单 小胖", "↑↓ 选 · E 说", "现在别按任何键", "书包里有货 · 去楼道电表箱藏"]:
		_fit("提示", line, 10, 8, 472)

	# 对话框 x=74 size=12，右边界 414
	for line in [
		"放学了。六点半之前得进家门。",
		"从垃圾桶里翻出一本还算干净的作业本。值。",
		"给小胖买了包辣条。他答应帮你圆谎。",
		"在楼下的黑暗里拍干净衣服，把硬币塞进鞋垫。",
		"《三国战记》一条命打到第三关。手都抖了。",
	]:
		_fit("对白", line, 12, 74, 414)

	# 底部一行：左边目标、右边提示，不许撞车
	var obj := "回家 · 还剩 88 分钟   拿着：作业本 通知单 小胖"
	var ow := font.get_string_size(obj, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	if 8 + ow > 320:
		fails.append("目标太长：%.0f（%s）" % [ow, obj])
	for room_id in Street.ROOMS:
		for spot in Street.ROOMS[room_id]["spots"]:
			var hint := "E · " + str(spot["label"])
			var hw := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			checks += 1
			if 8 + ow + 10 + hw > 472:
				fails.append("目标 + 提示撞车：%.0f + %.0f（%s）" % [ow, hw, hint])

	if fails.is_empty():
		print("HUD METRICS OK · %d 条文案" % checks)
		quit(0)
	else:
		for f in fails:
			print("FAIL " + f)
		quit(1)


func _fit(name: String, text: String, size: int, x: float, limit: float) -> void:
	checks += 1
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if x + w > limit:
		fails.append("%s：宽 %.0f，从 %.0f 起到 %.0f，超过 %.0f（%s）" % [name, w, x, x + w, limit, text])
