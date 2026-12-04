extends CharacterBody2D

## 主角：八方向走、Shift 跑、Ctrl 蹲；E 躲隔间由 main 管。

const WALK := 72.0
const RUN := 120.0
const CROUCH := 42.0
const SPRITE_SIZE := 32
## 3 帧走路按 0→1→2→1 播，两脚各迈一次，首尾接得上
const WALK_SEQ := [0, 1, 2, 1]
const WALK_FPS := 7.0

var hiding := false
var can_move := true
var facing := 1
var auto_dir := Vector2.ZERO
var sprite: Sprite2D
var shadow: Polygon2D
var shape: CollisionShape2D
var _dir := "down"
var _frame := 0
var _frame_time := 0.0
var _step_time := 0.0
var _frames := {}


func _ready() -> void:
	z_index = 0
	collision_layer = 2
	collision_mask = 1

	shadow = Polygon2D.new()
	var pts: Array[Vector2] = []
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(Vector2(cos(a) * 9.0, sin(a) * 3.0))
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.28)
	shadow.position = Vector2(0, -2)
	add_child(shadow)

	_frames = _load_frames()
	sprite = Sprite2D.new()
	sprite.texture = _frames[_dir][0]
	sprite.position = Vector2(0, -16)
	add_child(sprite)

	shape = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12, 8)
	shape.shape = box
	shape.position = Vector2(0, -5)
	add_child(shape)


## 四向各 3 帧，按横条切开；缺文件就退回旧的单张 32px
func _load_frames() -> Dictionary:
	var out := {}
	for name in ["down", "left", "right", "up"]:
		var path := "res://assets/sprites/player_%s_32.png" % name
		if not ResourceLoader.exists(path):
			out[name] = [_fallback()]
			continue
		var sheet: Texture2D = load(path)
		var frames: Array[Texture2D] = []
		for i in 3:
			var at := AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2(i * SPRITE_SIZE, 0, SPRITE_SIZE, SPRITE_SIZE)
			frames.append(at)
		out[name] = frames
	return out


func _fallback() -> Texture2D:
	var tex := load("res://assets/sprites/player_32.png")
	return tex if tex != null else PlaceholderTexture2D.new()


func _pick_dir(dir: Vector2) -> String:
	if absf(dir.x) > absf(dir.y):
		return "right" if dir.x > 0.0 else "left"
	if dir.y < 0.0:
		return "up"
	return "down"


func _physics_process(delta: float) -> void:
	if hiding or not can_move:
		velocity = Vector2.ZERO
		return

	var dir := _input_dir()
	var speed := WALK
	if auto_dir != Vector2.ZERO:
		dir = auto_dir
		speed = RUN
	elif Input.is_key_pressed(KEY_SHIFT):
		speed = RUN
	elif Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C):
		speed = CROUCH

	velocity = dir.normalized() * speed
	move_and_slide()

	var moving := dir != Vector2.ZERO
	if moving:
		var next := _pick_dir(dir)
		if next != _dir:
			_dir = next
			_frame = 0
			_frame_time = 0.0
		# 只有左右方向需要翻转；素材里 left/right 都是朝右画的
		sprite.flip_h = _dir == "left"
		_frame_time += delta * WALK_FPS
		while _frame_time >= 1.0:
			_frame_time -= 1.0
			_frame = (_frame + 1) % WALK_SEQ.size()
		_step_time -= delta
		if _step_time <= 0.0:
			_step_time = 0.40 if speed <= CROUCH else (0.30 if speed < RUN else 0.22)
			_play_step()
	else:
		_frame = 0
		_frame_time = 0.0
		_step_time = 0.0

	var frames: Array = _frames[_dir]
	if frames.size() > 1:
		sprite.texture = frames[WALK_SEQ[_frame] % frames.size()]
	sprite.position.y = -16.0
	if Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C):
		sprite.scale = Vector2(1.0, 0.92)
	else:
		sprite.scale = Vector2.ONE


func _play_step() -> void:
	var a := get_node_or_null("/root/Audio")
	if a != null:
		a.play_varied("step", -14.0)


func _input_dir() -> Vector2:
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1.0
	return dir


func hide_at(pos: Vector2) -> void:
	hiding = true
	can_move = false
	velocity = Vector2.ZERO
	position = pos
	sprite.visible = false
	shadow.visible = false
	shape.set_deferred("disabled", true)


func leave_hide() -> void:
	hiding = false
	can_move = true
	sprite.visible = true
	shadow.visible = true
	shape.set_deferred("disabled", false)
	position += Vector2(0, 10)


func is_hidden() -> bool:
	return hiding


func auto_step_to(target: Vector2) -> bool:
	var to := target - position
	if to.length() < 5.0:
		auto_dir = Vector2.ZERO
		return true
	auto_dir = to.normalized()
	return false
