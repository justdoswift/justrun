extends RefCounted

## 一局的纯逻辑：时钟、三属性、痕迹、怀疑、结果。不碰界面，headless 可测。

signal minute_passed(minute: int)

const SECOND_PER_MINUTE := 2.0

## 一天的每一段都是一次「出门」。start/end 是游戏分钟。
const RUNS := {
	"early": {
		"start": 8 * 60 + 5,      # 08:05 早读
		"end": 8 * 60 + 30,       # 08:30 收铃
		"name": "早读",
		"late": "上课铃响了，你还在走廊里。",
	},
	"street": {
		"start": 16 * 60 + 30,    # 16:30 放学
		"end": 18 * 60 + 30,      # 18:30 妈妈死线
		"name": "放学",
		"late": "天黑了。妈妈站在楼道口，手里拎着菜。",
	},
	"night": {
		"start": 21 * 60 + 30,    # 21:30 溜出门
		"end": 30 * 60,           # 次日 06:00
		"name": "包宿",
		"late": "天亮了，你还在网吧。",
	},
}

const DEFAULT_RUN := "early"

var run_id := DEFAULT_RUN
var hp := 100.0
var money := 12.0
var happy := 50.0
var minutes: int = RUNS[DEFAULT_RUN]["start"]
var state := "playing"
var reason := ""
var suspicion := 0
var happy_decay := 0.0        ## 每游戏分钟掉多少快乐（在路上会掉）
var arrived_home := false
var eaten := false
var verdict_text := ""

var traces

var _elapsed := 0.0
var _eaten_penalty_done := false


func _init() -> void:
	traces = preload("res://scripts/core/traces.gd").new()
	reset(DEFAULT_RUN)


func reset(which := run_id) -> void:
	run_id = which
	var run: Dictionary = RUNS.get(run_id, RUNS[DEFAULT_RUN])
	minutes = run["start"]
	hp = 100.0
	money = 12.0 if run_id == "early" else 5.0
	happy = 50.0
	state = "playing"
	reason = ""
	suspicion = 0
	happy_decay = 0.0
	arrived_home = false
	eaten = false
	verdict_text = ""
	_elapsed = 0.0
	_eaten_penalty_done = false
	traces.reset()


func run_name() -> String:
	return RUNS.get(run_id, RUNS[DEFAULT_RUN])["name"]


func deadline_minute() -> int:
	return RUNS.get(run_id, RUNS[DEFAULT_RUN])["end"]


func tick(delta: float) -> void:
	if state != "playing":
		return
	_elapsed += delta
	while _elapsed >= SECOND_PER_MINUTE:
		_elapsed -= SECOND_PER_MINUTE
		_step_minute()


func _step_minute() -> void:
	minutes += 1
	minute_passed.emit(minutes)
	if happy_decay > 0.0:
		add_happy(-happy_decay)
	if run_id == "street" and minutes >= 18 * 60 and not eaten and not _eaten_penalty_done:
		_eaten_penalty_done = true
		hurt(5.0)
	if minutes >= deadline_minute():
		minutes = deadline_minute()
		fail_run(RUNS.get(run_id, RUNS[DEFAULT_RUN])["late"])


func advance_minutes(value: int) -> void:
	if state != "playing" or value <= 0:
		return
	for i in value:
		_step_minute()
		if state != "playing":
			return


func hurt(value: float) -> void:
	hp = clampf(hp - value, 0.0, 100.0)
	if hp <= 0.0 and state == "playing":
		fail_run("你眼前一黑，醒过来已经在医务室。")


func heal(value: float) -> void:
	hp = clampf(hp + value, 0.0, 100.0)


func add_money(value: float) -> void:
	money = clampf(money + value, 0.0, 999.0)


func spend(value: float) -> bool:
	if money < value:
		return false
	money -= value
	return true


func add_happy(value: float) -> void:
	happy = clampf(happy + value, 0.0, 100.0)


func add_suspicion(value: int) -> void:
	suspicion = clampi(suspicion + value, 0, 5)


func fail_run(why: String) -> void:
	if state != "playing":
		return
	state = "caught"
	reason = why


func escape() -> void:
	if state != "playing":
		return
	state = "escaped"
	reason = "你从校门口溜了出去。"


func arrive_home(why := "你推开了家门。") -> void:
	if state != "playing":
		return
	arrived_home = true
	state = "escaped"
	reason = why


func eat() -> void:
	eaten = true


func is_playing() -> bool:
	return state == "playing"


func time_text() -> String:
	var m: int = minutes % (24 * 60)
	return "%02d:%02d" % [int(m) / 60, int(m) % 60]


func money_text() -> String:
	return "%d" % int(round(money))


## 妈妈的脸：0 平静 … 5 铁青
func suspicion_text() -> String:
	return ["没事", "有点疑心", "问了两句", "翻你书包", "门被反锁", "转学"][clampi(suspicion, 0, 5)]
