extends CharacterBody2D

## 通用 NPC：在两点之间巡逻，看得见就追。老师、妈妈、黄毛都挂这一套，只是参数不同。

signal caught(reason: String)
signal spotted
signal gave_up

enum State { IDLE, PATROL, CHASE, DONE }

const RED := Color("#b13e53")
const YELLOW := Color("#ffcd75")

var speed := 40.0
var chase_speed := 78.0
var vision_dist := 96.0
var vision_angle := deg_to_rad(52.0)
var catch_dist := 16.0
var look_time := 0.6
var patrol_a := Vector2(200, 140)
var patrol_b := Vector2(380, 140)
var catch_line := "别跑！"
var tex_path := ""
var fallback_color := Color("#94b0c2")
var active := true

var state := State.IDLE
var player: Node2D
var face_dir := Vector2.RIGHT
var detection := 0.0
var sees := false

var sprite: Sprite2D
var shadow: Polygon2D
var font: Font
var _to_b := true
var _bob := 0.0
var _lost := 0.0


func _ready() -> void:
	z_index = 4
	collision_layer = 4
	collision_mask = 1
	visible = false

	shadow = Polygon2D.new()
	var pts: Array[Vector2] = []
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(Vector2(cos(a) * 9.0, sin(a) * 3.0))
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.28)
	shadow.position = Vector2(0, -2)
	add_child(shadow)

	sprite = Sprite2D.new()
	if tex_path != "" and ResourceLoader.exists(tex_path):
		sprite.texture = load(tex_path)
	sprite.position = Vector2(0, -16)
	add_child(sprite)

	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12, 8)
	shape.shape = box
	shape.position = Vector2(0, -5)
	add_child(shape)

	font = load("res://assets/fonts/ark12.ttf")
	if font == null:
		font = ThemeDB.fallback_font


func setup(p: Node2D) -> void:
	player = p


func activate() -> void:
	if state == State.DONE:
		return
	active = true
	visible = true
	state = State.PATROL
	position = patrol_a
	face_dir = Vector2.RIGHT


func deactivate() -> void:
	active = false
	visible = false
	state = State.IDLE
	velocity = Vector2.ZERO


func _physics_process(delta: float) -> void:
	if not active or player == null or state == State.DONE:
		return

	match state:
		State.PATROL:
			_patrol(delta)
			_watch(delta)
		State.CHASE:
			_chase(delta)


func _patrol(delta: float) -> void:
	var target := patrol_b if _to_b else patrol_a
	var to := target - position
	if to.length() < 3.0:
		_to_b = not _to_b
		target = patrol_b if _to_b else patrol_a
		to = target - position
	face_dir = Vector2.RIGHT if to.x >= 0.0 else Vector2.LEFT
	velocity = Vector2(signf(to.x) * speed, 0.0)
	move_and_slide()
	_bob += delta * 8.0
	sprite.position.y = -16.0 + sin(_bob) * 0.8
	sprite.flip_h = face_dir.x < 0.0


func _chase(delta: float) -> void:
	var to := player.position - position
	var dist := to.length()
	face_dir = Vector2.RIGHT if to.x >= 0.0 else Vector2.LEFT
	sprite.flip_h = face_dir.x < 0.0
	velocity = to.normalized() * chase_speed if dist > 1.0 else Vector2.ZERO
	move_and_slide()
	_bob += delta * 14.0
	sprite.position.y = -16.0 + sin(_bob) * 1.2

	if dist < catch_dist:
		state = State.DONE
		velocity = Vector2.ZERO
		caught.emit(catch_line)
		return

	if not sees_player():
		_lost += delta
		if _lost > 2.5:
			_lost = 0.0
			detection = 0.0
			state = State.PATROL
			gave_up.emit()
	else:
		_lost = 0.0


func _watch(delta: float) -> void:
	sees = sees_player()
	if sees:
		detection = minf(1.0, detection + delta / maxf(0.05, look_time))
		if detection >= 1.0 and state != State.CHASE:
			state = State.CHASE
			detection = 1.0
			_lost = 0.0
			spotted.emit()
	else:
		detection = maxf(0.0, detection - delta / 0.5)
	queue_redraw()


func sees_player() -> bool:
	if player == null or not active:
		return false
	if player.has_method("is_hidden") and player.is_hidden():
		return false
	var to := player.position - position
	var dist := to.length()
	if dist > vision_dist:
		return false
	if face_dir.dot(to.normalized()) < cos(vision_angle * 0.5):
		return false
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(
		position + Vector2(0, -20),
		player.position + Vector2(0, -12),
		1
	)
	return space.intersect_ray(query).is_empty()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not active or state == State.DONE:
		return
	if sprite.texture == null:
		_draw_fallback_body()
	var origin := Vector2(0, -20)
	var pts := PackedVector2Array([origin])
	for i in 9:
		var a := face_dir.angle() - vision_angle * 0.5 + vision_angle * i / 8.0
		pts.append(origin + Vector2(cos(a), sin(a)) * vision_dist)
	var chasing := state == State.CHASE
	var cone := Color(0.9, 0.25, 0.25, 0.12) if chasing else Color(1.0, 0.82, 0.35, 0.07)
	draw_colored_polygon(pts, cone)
	draw_polyline(pts, Color(cone, 0.22), 1.0)
	if detection > 0.12:
		var mark := "！" if chasing else "？"
		var col := RED if chasing else YELLOW
		draw_string(font, Vector2(-4, -40), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)


## 没素材时的代码小人，保证任何情况下都能跑
func _draw_fallback_body() -> void:
	var y := -16.0 + sprite.position.y - 16.0
	draw_rect(Rect2(-5, y + 18, 10, 12), fallback_color)
	draw_rect(Rect2(-4, y + 6, 8, 12), fallback_color.lightened(0.15))
	draw_rect(Rect2(-4, y, 8, 7), Color("#efb08c"))
	draw_rect(Rect2(-5, y - 1, 10, 3), Color("#3a2a24"))
