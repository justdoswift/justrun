extends RefCounted

## 黄毛劫道的选择面板状态机：三选一，选完就关。

const Core := preload("res://scripts/core/shakedown.gd")

var active := false
var cursor := 0
var ctx := {}


func start(context: Dictionary) -> void:
	ctx = context
	cursor = 0
	active = true


func options() -> Array:
	return Core.OPTIONS


func current_id() -> String:
	var o := options()
	if cursor < 0 or cursor >= o.size():
		return ""
	return str(o[cursor])


func selectable() -> bool:
	return Core.available(current_id(), ctx)


func available(id: String) -> bool:
	return Core.available(id, ctx)


func reason_for(id: String) -> String:
	return Core.reason_for(id, ctx)


func label(id: String) -> String:
	return Core.label(id)


func move(step: int) -> void:
	var o := options()
	if o.is_empty():
		return
	cursor = posmod(cursor + step, o.size())


func confirm() -> String:
	if not selectable():
		return ""
	var id := current_id()
	active = false
	return id
