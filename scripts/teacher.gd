extends CharacterBody2D

## 班主任李老师：来回巡逻，看到主角会追；走到厕所门口会停下来查隔间。

signal player_caught(reason)
signal check_started
signal left_school

enum State { PATROL, CHECK, CHASE, LEAVE, DONE }

const SPEED := 46.0
const CHASE_SPEED := 94.0
const VISION_DIST := 84.0
const VISION_ANGLE := deg_to_rad(54.0)
const CATCH_DIST := 17.0
## 开场缓冲：进场景先站 3 秒，让玩家看清目标再开始巡逻
const START_GRACE := 3.0
const RED := Color("#b13e53")
const YELLOW := Color("#ffcd75")

var state := State.PATROL
var player: Node2D
var level: Node2D
var sprite: Sprite2D
var shadow: Polygon2D
var font: Font
var face_dir := Vector2.RIGHT
var detection := 0.0
var waypoint := Vector2(366, 168)
var lost_time := 0.0
var _bob := 0.0
var _announced := false
var grace := START_GRACE


func _ready() -> void:
	z_index = 0
	collision_layer = 4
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

	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/sprites/teacher_32.png")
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


func setup(p: Node2D, l: Node2D) -> void:
	player = p
	level = l


func _physics_process(delta: float) -> void:
	if state == State.DONE or player == null:
		return
	if grace > 0.0:
		grace -= delta
		velocity = Vector2.ZERO
		return

	match state:
		State.PATROL:
			_patrol(delta)
			_watch(delta)
			if position.distance_to(waypoint) < 2.0:
				position = waypoint
				if waypoint.x > 360.0:
					_arrive_toilet()
				else:
					waypoint = Vector2(366, 168)
					face_dir = Vector2.RIGHT
		State.CHECK:
			velocity = Vector2.ZERO
			face_dir = Vector2.RIGHT
		State.CHASE:
			_chase(delta)
		State.LEAVE:
			_leave(delta)
			_watch(delta)
			if position.x < 26.0:
				state = State.DONE
				visible = false
				set_physics_process(false)
				left_school.emit()


func _patrol(delta: float) -> void:
	var to := waypoint - position
	face_dir = Vector2.RIGHT if to.x >= 0.0 else Vector2.LEFT
	velocity = face_dir * SPEED
	move_and_slide()
	_bob += delta * 8.0
	sprite.position.y = -16.0 + sin(_bob) * 0.8
	sprite.flip_h = face_dir.x < 0.0


func _chase(delta: float) -> void:
	var to := player.position - position
	var dist := to.length()
	face_dir = Vector2.RIGHT if to.x >= 0.0 else Vector2.LEFT
	sprite.flip_h = face_dir.x < 0.0
	velocity = to.normalized() * CHASE_SPEED if dist > 1.0 else Vector2.ZERO
	move_and_slide()
	_bob += delta * 14.0
	sprite.position.y = -16.0 + sin(_bob) * 1.2

	if dist < CATCH_DIST:
		state = State.DONE
		player_caught.emit("班主任：花永奇，你给我站住！")
		return

	if not sees_player():
		lost_time += delta
		if lost_time > 2.5:
			lost_time = 0.0
			detection = 0.0
			state = State.LEAVE
			waypoint = Vector2(20, 160)
	else:
		lost_time = 0.0


func _leave(delta: float) -> void:
	velocity = Vector2(-SPEED, 0)
	face_dir = Vector2.LEFT
	sprite.flip_h = true
	move_and_slide()
	_bob += delta * 8.0
	sprite.position.y = -16.0 + sin(_bob) * 0.8


func _watch(delta: float) -> void:
	if sees_player():
		detection = minf(1.0, detection + delta / 0.7)
		if detection >= 1.0 and state != State.CHASE:
			state = State.CHASE
			lost_time = 0.0
	else:
		detection = maxf(0.0, detection - delta / 0.5)
	queue_redraw()


func _arrive_toilet() -> void:
	face_dir = Vector2.RIGHT
	if player.is_hidden():
		state = State.CHECK
		if not _announced:
			_announced = true
			check_started.emit()
	elif level.is_in_toilet(player.position):
		state = State.CHASE
	else:
		state = State.LEAVE
		waypoint = Vector2(20, 160)


func finish_check() -> void:
	if state == State.CHECK:
		state = State.LEAVE
		waypoint = Vector2(20, 160)


func sees_player() -> bool:
	if player == null or player.is_hidden():
		return false
	var to := player.position - position
	var dist := to.length()
	if dist > VISION_DIST:
		return false
	if face_dir.dot(to.normalized()) < cos(VISION_ANGLE * 0.5):
		return false
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(
		position + Vector2(0, -8),
		player.position + Vector2(0, -8),
		1
	)
	return space.intersect_ray(query).is_empty()


func _process(delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if state == State.DONE:
		return
	var origin := Vector2(0, -6)
	var pts := PackedVector2Array([origin])
	for i in 9:
		var a := face_dir.angle() - VISION_ANGLE * 0.5 + VISION_ANGLE * i / 8.0
		pts.append(origin + Vector2(cos(a), sin(a)) * VISION_DIST)
	var cone := Color(1.0, 0.82, 0.35, 0.07) if state != State.CHASE else Color(0.9, 0.25, 0.25, 0.13)
	draw_colored_polygon(pts, cone)
	draw_polyline(pts, Color(cone, 0.22), 1.0)
	if detection > 0.12:
		var mark := "！" if detection >= 1.0 else "？"
		var col := RED if detection >= 1.0 else YELLOW
		draw_string(font, Vector2(-4, -40), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)
