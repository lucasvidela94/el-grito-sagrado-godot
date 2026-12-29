class_name SelectionController
extends RefCounted

const GROUP_SPACING := 0.95
const DRAG_THRESHOLD := 12.0

var battle: BattleScreen
var selected_units: Array[Unit] = []
var selected_building: Building = null
var dragging := false
var drag_start := Vector2.ZERO
var drag_now := Vector2.ZERO
var drag_moved := false
var drag_layer: Control

func _init(owner_battle: BattleScreen, host: Node) -> void:
	battle = owner_battle
	var canvas := CanvasLayer.new()
	canvas.layer = 5
	host.add_child(canvas)
	drag_layer = Control.new()
	drag_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	drag_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(drag_layer)
	drag_layer.draw.connect(_draw_drag_box)

func clear() -> void:
	for unit in selected_units:
		if is_instance_valid(unit):
			unit.set_selected(false)
	selected_units.clear()
	if selected_building != null and is_instance_valid(selected_building):
		selected_building.set_selected(false)
	selected_building = null
	battle.hud.refresh(0.0)

func forget_unit(unit: Unit) -> void:
	selected_units.erase(unit)

func forget_building(building: Building) -> void:
	if selected_building == building:
		selected_building = null

func select_units(list: Array, add: bool = false) -> void:
	if not add:
		clear()
	elif selected_building != null and is_instance_valid(selected_building):
		selected_building.set_selected(false)
		selected_building = null
	for candidate in list:
		var unit := candidate as Unit
		if not selected_units.has(unit):
			selected_units.append(unit)
			unit.set_selected(true)
	battle.hud.refresh(0.0)

func select_building(building: Building) -> void:
	clear()
	selected_building = building
	building.set_selected(true)
	battle.hud.refresh(0.0)

func begin_drag(screen_pos: Vector2) -> void:
	dragging = true
	drag_start = screen_pos
	drag_now = screen_pos
	drag_moved = false

func update_drag(screen_pos: Vector2) -> void:
	if not dragging:
		return
	drag_now = screen_pos
	if drag_start.distance_to(drag_now) > 10.0:
		drag_moved = true
	drag_layer.queue_redraw()

func end_drag(add: bool) -> void:
	if not dragging:
		return
	dragging = false
	if drag_moved and drag_start.distance_to(drag_now) > DRAG_THRESHOLD:
		_box_select(Rect2(drag_start, drag_now - drag_start).abs(), add)
	elif not drag_moved:
		click_select(drag_now, add)
	drag_layer.queue_redraw()

func click_select(screen_pos: Vector2, add: bool) -> void:
	var picked: Node2D = battle.pick_entity(battle.screen_to_world(screen_pos))
	if picked is Unit and (picked as Unit).team == 1:
		var unit := picked as Unit
		if add and selected_units.has(unit):
			selected_units.erase(unit)
			unit.set_selected(false)
			battle.hud.refresh(0.0)
		elif add:
			select_units([unit], true)
		else:
			select_units([unit])
		Audio.sfx("elegir", 0.45)
	elif picked is Building and (picked as Building).team == 1:
		select_building(picked as Building)
		Audio.sfx("elegir", 0.45)
	else:
		clear()

func _box_select(rect: Rect2, add: bool) -> void:
	var found: Array = []
	for unit in battle.units:
		if not is_instance_valid(unit) or not unit.alive or unit.team != 1:
			continue
		var screen: Vector2 = unit.get_global_transform_with_canvas().origin
		if rect.has_point(screen):
			found.append(unit)
	if not found.is_empty():
		select_units(found, add)
		Audio.sfx("elegir", 0.45)
	elif not add:
		clear()

func _move_point(base: Vector2) -> Vector2:
	var cell := Vector2i(floori(base.x), floori(base.y))
	if battle.is_solid(cell):
		var open: Vector2i = battle.grid.nearest_open(cell)
		if open.x >= 0:
			return Vector2(open.x + 0.5, open.y + 0.5)
	return Vector2(clampf(base.x, 0.6, float(battle.map_size) - 0.6), clampf(base.y, 0.6, float(battle.map_size) - 0.6))

func _move_group(list: Array, base: Vector2) -> void:
	var count := list.size()
	var columns := int(ceil(sqrt(float(count))))
	var rows := int(ceil(float(count) / float(columns)))
	var anchor := _move_point(base)
	for i in count:
		var unit := list[i] as Unit
		var col := i % columns
		var row_index := i / columns
		var point := Vector2(anchor.x + (col - (columns - 1) * 0.5) * GROUP_SPACING, anchor.y + (row_index - (rows - 1) * 0.5) * GROUP_SPACING)
		if battle.is_solid(Vector2i(floori(point.x), floori(point.y))):
			point = anchor
		point.x = clampf(point.x, 0.6, float(battle.map_size) - 0.6)
		point.y = clampf(point.y, 0.6, float(battle.map_size) - 0.6)
		unit.order_move(point)

func issue_order(point: Vector2) -> void:
	if selected_units.is_empty():
		return
	var picked: Node2D = battle.pick_entity(point)
	var workers: Array[Unit] = []
	var others: Array[Unit] = []
	for unit in selected_units:
		if unit.is_worker:
			workers.append(unit)
		else:
			others.append(unit)
	if picked is Unit and (picked as Unit).team != 1:
		for unit in selected_units:
			unit.order_attack(picked)
		battle.overlay.add_marker(Iso.project(picked.spot.x, picked.spot.y), Style.BAD)
		Audio.sfx("ataque", 0.55)
		return
	if picked is Building and (picked as Building).team != 1:
		for unit in selected_units:
			unit.order_attack(picked)
		battle.overlay.add_marker(Iso.project(picked.pos_u().x, picked.pos_u().y), Style.BAD)
		Audio.sfx("ataque", 0.55)
		return
	if picked is Building and (picked as Building).team == 1 and not (picked as Building).complete and not workers.is_empty():
		for unit in workers:
			unit.order_build(picked)
		if not others.is_empty():
			_move_group(others, picked.pos_u() + Vector2(0.0, float((picked as Building).size) * 0.5 + 1.5))
		battle.overlay.add_marker(Iso.project(picked.pos_u().x, picked.pos_u().y), Style.GOLD)
		Audio.sfx("orden", 0.5)
		return
	if picked is ResourceNode and not workers.is_empty():
		for unit in workers:
			unit.order_gather(picked)
		if not others.is_empty():
			_move_group(others, (picked as ResourceNode).spot + Vector2(1.4, 0.8))
		battle.overlay.add_marker(Iso.project((picked as ResourceNode).spot.x, (picked as ResourceNode).spot.y), Style.RING)
		Audio.sfx("orden", 0.5)
		return
	_move_group(selected_units, point)
	battle.overlay.add_marker(Iso.project(point.x, point.y), Style.RING)
	Audio.sfx("orden", 0.5)

func _draw_drag_box() -> void:
	if not dragging or not drag_moved:
		return
	var rect := Rect2(drag_start, drag_now - drag_start).abs()
	drag_layer.draw_rect(rect, Color(0.72, 0.95, 0.62, 0.14), true)
	drag_layer.draw_rect(rect, Color(0.82, 1.0, 0.72, 0.85), false, 1.6)
