extends RefCounted

## 盘问界面状态机：三问，每题从口供池里挑。说不出口的选项留着让你看见原因。

const Alibi := preload("res://scripts/core/alibi.gd")

var ctx := {}
var answers := {}
var index := 0
var cursor := 0
var active := false


func start(context: Dictionary) -> void:
	ctx = context
	answers = {}
	index = 0
	cursor = 0
	active = true


func question() -> Dictionary:
	if index >= Alibi.QUESTIONS.size():
		return {}
	return Alibi.QUESTIONS[index]


func question_text() -> String:
	return question().get("ask", "")


func options() -> Array:
	return question().get("opts", [])


func current_id() -> String:
	var o := options()
	if cursor < 0 or cursor >= o.size():
		return ""
	return o[cursor]


func selectable() -> bool:
	var id := current_id()
	if id == "":
		return false
	return id == "silent" or Alibi.available(id, ctx)


func block_reason() -> String:
	var id := current_id()
	if id == "silent":
		return ""
	return Alibi.why_not(id, ctx)


func available(id: String) -> bool:
	if id == "silent":
		return true
	return Alibi.available(id, ctx)


func reason_for(id: String) -> String:
	if id == "silent":
		return ""
	return Alibi.why_not(id, ctx)


func label(id: String) -> String:
	return Alibi.option_text(id)


func move(step: int) -> void:
	var o := options()
	if o.is_empty():
		return
	cursor = posmod(cursor + step, o.size())


func confirm() -> bool:
	if not selectable():
		return false
	answers[question()["id"]] = current_id()
	index += 1
	cursor = 0
	if index >= Alibi.QUESTIONS.size():
		active = false
	return true


func progress_text() -> String:
	return "%d / %d" % [mini(index + 1, Alibi.QUESTIONS.size()), Alibi.QUESTIONS.size()]


func spoken_text() -> String:
	var parts := []
	for q in Alibi.QUESTIONS:
		if answers.has(q["id"]):
			parts.append(label(str(answers[q["id"]])))
	return "  ".join(parts)
