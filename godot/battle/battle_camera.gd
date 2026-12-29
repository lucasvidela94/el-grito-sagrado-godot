class_name BattleCamera
extends Camera2D

const PAN_SPEED := 950.0
const ZOOM_MIN := 0.36
const ZOOM_MAX := 1.25
const MARGIN := 140.0

var map_size := 76.0
var _bounds := Rect2()

func configure(size: float, center: Vector2) -> void:
	map_size = size
	var corners: Array[Vector2] = [Iso.project(0.0, 0.0), Iso.project(size, 0.0), Iso.project(size, size), Iso.project(0.0, size)]
	var low := corners[0]
	var high := corners[0]
	for corner in corners:
		low = low.min(corner)
		high = high.max(corner)
	_bounds = Rect2(low, high - low)
	position = center
	clamp_position()

func clamp_position() -> void:
	position.x = clampf(position.x, _bounds.position.x - MARGIN, _bounds.end.x + MARGIN)
	position.y = clampf(position.y, _bounds.position.y - MARGIN, _bounds.end.y + MARGIN)

func zoom_by(factor: float) -> void:
	var value := clampf(zoom.x * factor, ZOOM_MIN, ZOOM_MAX)
	zoom = Vector2(value, value)

func focus(world_px: Vector2) -> void:
	position = world_px
	clamp_position()

func pan_from_keys(delta: float) -> void:
	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.y += 1.0
	if direction != Vector2.ZERO:
		position += direction.normalized() * PAN_SPEED * delta / zoom.x
		clamp_position()
