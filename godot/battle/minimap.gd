class_name Minimap
extends Control

var battle: Node = null
var bounds := Rect2()
var _scale := 1.0
var _offset := Vector2.ZERO
var _last_size := Vector2.ZERO

func setup(owner_battle: BattleScreen) -> void:
	battle = owner_battle
	custom_minimum_size = Vector2(196, 156)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _recalculate() -> void:
	var size_u: float = float(battle.map_size)
	var corners: Array[Vector2] = [Iso.project(0.0, 0.0), Iso.project(size_u, 0.0), Iso.project(size_u, size_u), Iso.project(0.0, size_u)]
	var min_p := corners[0]
	var max_p := corners[0]
	for corner in corners:
		min_p = min_p.min(corner)
		max_p = max_p.max(corner)
	bounds = Rect2(min_p, max_p - min_p)
	var pad := 6.0
	var usable := size - Vector2(pad * 2.0, pad * 2.0)
	_scale = minf(usable.x / bounds.size.x, usable.y / bounds.size.y)
	_offset = (size - bounds.size * _scale) * 0.5

func _to_map(world_px: Vector2) -> Vector2:
	return _offset + (world_px - bounds.position) * _scale

func _draw() -> void:
	if battle == null:
		return
	if size != _last_size:
		_last_size = size
		_recalculate()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.03, 0.02, 0.9))
	var inner := Rect2(_offset, bounds.size * _scale)
	draw_rect(inner, Color("3d5a2a"))
	for node in battle.nodes:
		if is_instance_valid(node) and node.alive:
			var p := _to_map(Iso.project(node.spot.x, node.spot.y))
			if inner.has_point(p):
				draw_circle(p, 1.6, Color("1f3a18"))
	for building in battle.buildings:
		if not is_instance_valid(building) or not building.alive:
			continue
		var color := Style.PLAYER_COLOR if building.team == 1 else Style.ENEMY_COLOR
		var rect: Rect2 = building.footprint_rect()
		var a := _to_map(Iso.project(rect.position.x, rect.position.y))
		var b := _to_map(Iso.project(rect.end.x, rect.end.y))
		var top_left := Vector2(minf(a.x, b.x) - 1.5, minf(a.y, b.y) - 1.5)
		var rect_size := Vector2(absf(b.x - a.x) + 3.0, absf(b.y - a.y) + 3.0)
		draw_rect(Rect2(top_left, rect_size), color)
	for unit in battle.units:
		if not is_instance_valid(unit) or not unit.alive:
			continue
		var p2 := _to_map(Iso.project(unit.spot.x, unit.spot.y))
		draw_circle(p2, 2.0, Style.PLAYER_COLOR if unit.team == 1 else Style.ENEMY_COLOR)
	var span: float = battle.get_viewport_rect().size.x / float(battle.camera.zoom.x)
	var top: Vector2 = battle.camera.position + Vector2(-span * 0.5, -span * 0.28)
	var bottom: Vector2 = battle.camera.position + Vector2(span * 0.5, span * 0.28)
	var a2 := _to_map(top)
	var b2 := _to_map(bottom)
	var top_left2 := Vector2(minf(a2.x, b2.x), minf(a2.y, b2.y))
	var view_rect := Rect2(top_left2, Vector2(absf(b2.x - a2.x), absf(b2.y - a2.y)))
	draw_rect(view_rect, Color(1, 1, 1, 0.55), false, 1.0)

func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and battle != null:
		var local := click.position
		var world_px := (local - _offset) / _scale + bounds.position
		battle.focus_camera(world_px)
		accept_event()
