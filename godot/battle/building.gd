class_name Building
extends Node2D

signal died(building: Building)
signal attacked(attacker: Building, target: Node2D, ranged: bool)
signal completed(building: Building)
signal train_finished(building: Building, unit_type: String)

var battle: BattleScreen
var type_key := ""
var def: BuildingDef = BuildingDef.new()
var team := 1
var cell := Vector2i.ZERO
var size := 2
var spot := Vector2.ZERO
var hp := 1.0
var max_hp := 1.0
var progress := 1.0
var complete := true
var build_time := 10.0
var queue: Array[String] = []
var queue_timer := 0.0
var drop_kinds := ""
var trains: Array[String] = []
var atk := 0.0
var range_attack := 0.0
var cooldown := 2.0
var attack_timer := 0.0
var target: Node2D = null
var think_timer := 0.0
var selected := false
var alive := true
var anim: SheetAnim
var _sprite: Sprite2D

func setup(owner_battle: BattleScreen, type_name: String, team_id: int, top_left: Vector2i, built: bool = true) -> void:
	battle = owner_battle
	type_key = type_name
	team = team_id
	def = GameData.building(type_name)
	size = def.size
	cell = top_left
	spot = Vector2(cell.x + size * 0.5, cell.y + size * 0.5)
	position = Iso.project(spot.x, spot.y)
	max_hp = def.max_hp
	build_time = def.build_time
	progress = 1.0 if built else 0.0
	complete = built
	hp = max_hp * (0.05 + 0.95 * progress)
	drop_kinds = def.drop_kinds
	var custom_trains: bool = team_id == 1 and battle.scenario.player.trains.has(type_name)
	if not custom_trains:
		for entry in def.trains:
			trains.append(entry)
	for entry in battle.extra_trains(team, type_name):
		if not trains.has(entry):
			trains.append(entry)
	atk = def.attack
	range_attack = def.attack_range
	cooldown = def.cooldown
	_sprite = Sprite2D.new()
	add_child(_sprite)
	anim = SheetAnim.new(_sprite, def.sprite_key, battle.team_color(team))
	_refresh_visual()

func pos_u() -> Vector2:
	return spot

func display_name() -> String:
	return def.display_name

func footprint_rect() -> Rect2:
	return Rect2(cell.x, cell.y, size, size)

func edge_distance(point: Vector2) -> float:
	var rect := footprint_rect()
	var closest := Vector2(clampf(point.x, rect.position.x, rect.end.x), clampf(point.y, rect.position.y, rect.end.y))
	return maxf(0.0, point.distance_to(closest))

func _refresh_visual() -> void:
	if complete:
		anim.set_static("idle", 0 if type_key != "palenque" else posmod(cell.x * 5 + cell.y * 3, 16))
	elif anim.has_anim("obra"):
		anim.set_static("obra", 0)
	else:
		anim.set_static("idle", 0)
	queue_redraw()

func add_build(work_seconds: float) -> void:
	if complete or not alive:
		return
	var previous := progress
	progress = minf(1.0, progress + work_seconds / build_time)
	hp = minf(max_hp, hp + max_hp * 0.95 * (progress - previous))
	if progress >= 1.0:
		complete = true
		_refresh_visual()
		completed.emit(self)

func tick(delta: float) -> void:
	if not alive:
		return
	if not complete:
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	think_timer -= delta
	if atk > 0.0:
		if target == null or not is_instance_valid(target) or not target.alive:
			target = null
			if think_timer <= 0.0:
				think_timer = 0.3
				target = battle.find_enemy_near(team, spot, range_attack + size * 0.5)
		if target != null and is_instance_valid(target) and target.alive:
			if edge_distance(target.pos_u()) <= range_attack + size * 0.25:
				if attack_timer <= 0.0:
					attack_timer = cooldown
					var damage: float = Combat.damage(self, target)
					attacked.emit(self, target, true)
					target.take_damage(damage, self)
			else:
				target = null
				think_timer = 0.0
	if not queue.is_empty():
		queue_timer += delta
		var unit_type := queue[0]
		var unit_def: UnitDef = GameData.unit(unit_type)
		if queue_timer >= unit_def.train_time:
			queue.pop_front()
			queue_timer = 0.0
			train_finished.emit(self, unit_type)
			queue_redraw()

func take_damage(amount: float, _attacker: Node2D = null) -> void:
	if not alive:
		return
	hp -= amount
	queue_redraw()
	if hp <= 0.0:
		hp = 0.0
		die()

func die() -> void:
	if not alive:
		return
	alive = false
	selected = false
	died.emit(self)
	if anim.has_anim("ruina"):
		anim.set_static("ruina", 0)
	var tween := create_tween()
	tween.tween_interval(1.5)
	tween.tween_callback(queue_free)

func set_selected(value: bool) -> void:
	selected = value
	queue_redraw()

func _local(x: float, z: float) -> Vector2:
	return Iso.project(x, z) - Iso.project(spot.x, spot.y)

func _draw() -> void:
	if not alive:
		return
	if selected:
		var rect := footprint_rect().grow(0.12)
		var color := Style.RING if team == 1 else Style.BAD
		var pts := PackedVector2Array([
			_local(rect.position.x, rect.position.y),
			_local(rect.end.x, rect.position.y),
			_local(rect.end.x, rect.end.y),
			_local(rect.position.x, rect.end.y),
		])
		pts.append(pts[0])
		draw_polyline(pts, color, 2.6, true)
	var width := clampf(size * 26.0, 36.0, 120.0)
	var top := -anim.anchor_y - 12.0
	if not complete:
		draw_rect(Rect2(-width * 0.5 - 1.0, top - 1.0, width + 2.0, 7.0), Color(0.05, 0.03, 0.02, 0.85))
		draw_rect(Rect2(-width * 0.5, top, width * clampf(progress, 0.0, 1.0), 5.0), Style.GOLD)
	elif hp < max_hp:
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		draw_rect(Rect2(-width * 0.5 - 1.0, top - 1.0, width + 2.0, 6.0), Color(0.05, 0.03, 0.02, 0.85))
		draw_rect(Rect2(-width * 0.5, top, width * ratio, 4.0), Color("8fd18a").lerp(Color("e47a6a"), 1.0 - ratio))
