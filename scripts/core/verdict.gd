extends RefCounted

## 盘问判定：纯函数，无副作用。玩法核心，必须能 headless 覆盖。
## judge() 吃「三句口供 + 身上的痕迹」，吐「破了几个绽 + 妈妈的反应 + 代价」。

const Alibi := preload("res://scripts/core/alibi.gd")


static func judge(answers: Dictionary, ctx: Dictionary) -> Dictionary:
	var breaks := []
	var silent := 0

	for q in Alibi.QUESTIONS:
		var qid: String = q["id"]
		var aid := str(answers.get(qid, "silent"))
		if aid == "silent":
			silent += 1
			continue
		if not Alibi.OPTIONS.has(aid):
			continue
		var opt: Dictionary = Alibi.OPTIONS[aid]
		var text: String = opt.get("text", aid)

		for req in opt.get("requires", []):
			if not ctx.get(req, false):
				breaks.append("「%s」根本说不出口" % text)

		for nq in opt.get("needs", {}):
			var allowed: Array = opt["needs"][nq]
			var other := str(answers.get(nq, ""))
			if not allowed.has(other):
				breaks.append("「%s」跟「%s」对不上" % [text, Alibi.option_text(other)])

		for c in opt.get("conflicts", []):
			if ctx.get("traces", null) != null and ctx.traces.has(c):
				breaks.append("身上有%s，「%s」瞒不过去" % [ctx.traces.label(c), text])

	# 书包里的点卡是硬证据，不管嘴上怎么说都会翻出来
	if ctx.get("traces", null) != null and ctx.traces.has("loot"):
		breaks.append("书包里的点卡被翻出来了")

	for pair in Alibi.CONFLICTS:
		if _says(answers, pair[0]) and _says(answers, pair[1]):
			breaks.append("「%s」和「%s」自相矛盾" % [Alibi.option_text(pair[0]), Alibi.option_text(pair[1])])

	return _result(breaks, silent)


static func _says(answers: Dictionary, id: String) -> bool:
	for qid in answers:
		if str(answers[qid]) == id:
			return true
	return false


static func _result(breaks: Array, silent: int) -> Dictionary:
	var count := breaks.size()
	var susp := 0
	var happy := 0.0
	var hp := 0.0
	var money := 0
	var title := ""
	var text := ""

	if count == 0 and silent == 0:
		title = "蒙混过关"
		text = "妈妈把菜放下：“洗手，吃饭。”"
		susp = -1
		happy = 5.0
	elif count == 0:
		title = "问不出话"
		text = "妈妈盯了你一会儿：“你不说话，我也知道个大概。”"
		susp = mini(silent, 2)
		happy = -2.0
	elif count <= 2:
		title = "被戳了两下"
		text = "妈妈把手在围裙上擦了擦：“你再说一遍。”"
		susp = count
		happy = -8.0
		money = 1
	else:
		title = "露馅了"
		text = "妈妈一把拉开你的书包。"
		susp = 3
		happy = -15.0
		hp = 5.0
		money = 2

	return {
		"breaks": breaks,
		"count": count,
		"silent": silent,
		"suspicion": susp,
		"happy": happy,
		"hp": hp,
		"money": money,
		"title": title,
		"text": text,
	}
