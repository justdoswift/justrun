extends Node

## 全局音效：预加载 assets/audio/*.wav，用一组播放器轮播。
## 用 Audio.play("coin") / Audio.play_varied("step", -12.0) 调用。

const NAMES := [
	"step", "door", "pickup", "coin", "arcade", "claw", "caught",
	"knock", "heartbeat", "blip", "confirm", "wrong", "wash", "stash",
]

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _enabled := true


func _ready() -> void:
	# 无头测试没有音频设备，也不该留下播放器引用
	_enabled = DisplayServer.get_name() != "headless"
	if not _enabled:
		return
	for n in NAMES:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func _exit_tree() -> void:
	for p in _players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_players.clear()
	_streams.clear()


func play(name: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not _enabled:
		return
	var stream: AudioStream = _streams.get(name)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func play_varied(name: String, volume_db := 0.0) -> void:
	play(name, volume_db, randf_range(0.92, 1.08))
