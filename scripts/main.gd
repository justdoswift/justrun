extends Node2D

## 入口：一天怎么过。
##   --run=school   只玩早读那一段（M0）
##   --run=street   只玩放学那一段（M1）
##   不带参数       早读跑出去之后，直接接上放学那一段

const SchoolRun := preload("res://scripts/scenes/school_run.gd")
const StreetRun := preload("res://scripts/scenes/street_run.gd")

var current: Node2D
var forced := ""


func _ready() -> void:
	forced = _arg("--run=")
	_start(forced if forced != "" else "school")


func _arg(prefix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.trim_prefix(prefix)
	return ""


func _start(id: String) -> void:
	if current != null and is_instance_valid(current):
		current.queue_free()
	current = StreetRun.new() if id == "street" else SchoolRun.new()
	add_child(current)
	if current.has_signal("finished"):
		current.connect("finished", _on_run_finished)


func _on_run_finished(escaped: bool) -> void:
	if escaped and forced == "":
		_start("street")
