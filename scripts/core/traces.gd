extends RefCounted

## 痕迹：局内做过的事在身上留下的证据。清不干净，回家就得解释。

const DEFS := {
	"smoke":  {"name": "一身烟味",   "max": 3},
	"coins":  {"name": "裤兜里叮当响", "max": 3},
	"loot":   {"name": "书包里有货", "max": 2},
	"dirty":  {"name": "衣服脏了",   "max": 2},
	"hair":   {"name": "头发乱",     "max": 2},
	"oil":    {"name": "手上有油",   "max": 2},
	"dark":   {"name": "黑眼圈",     "max": 3},
}

var level := {}

const ORDER := ["smoke", "coins", "loot", "dirty", "hair", "oil", "dark"]


func reset() -> void:
	level.clear()


func add(id: String, amount := 1) -> void:
	if not DEFS.has(id):
		return
	var top: int = DEFS[id]["max"]
	level[id] = clampi(int(level.get(id, 0)) + amount, 0, top)


func clear(id: String, amount := 1) -> void:
	if not level.has(id):
		return
	var left: int = int(level[id]) - amount
	if left <= 0:
		level.erase(id)
	else:
		level[id] = left


func clear_all(id: String) -> void:
	level.erase(id)


func get_level(id: String) -> int:
	return int(level.get(id, 0))


func has(id: String) -> bool:
	return get_level(id) > 0


func total() -> int:
	var sum := 0
	for id in level:
		sum += int(level[id])
	return sum


func active() -> Array:
	var out := []
	for id in ORDER:
		if has(id):
			out.append(id)
	return out


func label(id: String) -> String:
	return DEFS.get(id, {}).get("name", id)


## 回家那一刻写在脸上的东西，一行短文本
func summary() -> String:
	var parts := []
	for id in active():
		parts.append("%s%s" % [label(id), "" if get_level(id) <= 1 else "x%d" % get_level(id)])
	return "  ".join(parts)


func snapshot() -> Dictionary:
	return level.duplicate(true)
