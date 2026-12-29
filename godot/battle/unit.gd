class_name Unit
extends Node2D

var battle: BattleScreen
var type_key := ""
var def: UnitDef = UnitDef.new()
var team := 1
var hp := 1.0
var max_hp := 1.0
var radius := 0.4
var speed := 2.0
var atk := 0.0
var armor := 0.0
var range_attack := 0.0
var cooldown := 1.5
var sight := 7.0
var is_worker := false
var carry_kind := ""
var carry_amount := 0.0
var carry_capacity := 10.0
var gather_kind := "m"
var state := "idle"
var order: Dictionary = {}
var target: Node2D = null
var spot := Vector2.ZERO
var path: Array[Vector2] = []
var path_index := 0
var heading := 0.0
var attack_timer := 0.0
var attack_anim_left := 0.0
var think_timer := 0.0
var repath_timer := 0.0
var path_goal := Vector2(1e9, 1e9)
var work_clock := 0.0
var selected := false
var alive := true
var anim: SheetAnim
var _sprite: Sprite2D

func setup(owner_battle: Node, type_name: String, team_id: int, point: Vector2) -> void:
	battle = owner_battle
	type_key = type_name
	team = team_id
	def = GameData.unit(type_name)
	hp = def.max_hp
	max_hp = hp
	radius = def.radius + 0.14
	speed = def.speed
	atk = def.attack
	armor = def.armor
	range_attack = def.attack_range
	cooldown = def.cooldown
	sight = def.sight
	is_worker = def.worker
	spot = point
	heading = randf() * TAU
	position = Iso.project(spot.x, spot.y)
	_sprite = Sprite2D.new()
	add_child(_sprite)
	anim = SheetAnim.new(_sprite, def.sprite_key, battle.team_color(team))
	anim.set_anim("idle")

func pos_u() -> Vector2:
	return spot

func display_name() -> String:
	return def.display_name

func is_military() -> bool:
	return def.military

func tick(delta: float) -> void:
	if state == "dead":
		anim.advance(delta, heading)
		return
	if not alive:
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	think_timer -= delta
	repath_timer -= delta
	attack_anim_left = maxf(0.0, attack_anim_left - delta)
	if is_military() and think_timer <= 0.0 and (state == "idle" or (state == "move" and str(order.get("type", "")) == "attack_move")):
		think_timer = 0.3
		var enemy: Node2D = battle.find_enemy_near(team, spot, sight)
		if enemy != null:
			order = {"type": "attack", "target": enemy, "auto": true}
			target = enemy
			state = "attack"
			path.clear()
	match state:
		"move":
			_tick_move(delta)
		"attack":
			_tick_attack(delta)
		"gather":
			_tick_gather(delta)
		"return":
			_tick_return(delta)
		"build":
			_tick_build(delta)
		_:
			pass
	_animate(delta)

func _animate(delta: float) -> void:
	var want := "idle"
	if state == "move" or state == "return":
		want = "walk"
	elif state == "attack":
		if attack_anim_left > 0.0 and anim.has_anim("attack"):
			want = "attack"
		elif atk <= 0.0 and anim.has_anim("walk"):
			want = "walk"
	elif state == "gather" or state == "build":
		if anim.has_anim("work"):
			want = "work"
		elif anim.has_anim("attack"):
			want = "attack"
	if not anim.has_anim(want):
		want = "idle"
	if want != anim.anim_name:
		anim.set_anim(want, want == "attack")
	anim.advance(delta, heading)

func _step(delta: float) -> bool:
	if path.is_empty() or path_index >= path.size():
		return true
	var remaining := speed * delta
	while remaining > 0.0 and path_index < path.size():
		var next: Vector2 = path[path_index]
		var to := next - spot
		var dist_left := to.length()
		if dist_left <= remaining or dist_left < 0.0001:
			spot = next
			remaining -= dist_left
			path_index += 1
		else:
			heading = atan2(to.x, to.y)
			spot += to / dist_left * remaining
			remaining = 0.0
	position = Iso.project(spot.x, spot.y)
	return path_index >= path.size()

func _set_path(point: Vector2) -> void:
	path = battle.find_path(spot, point)
	path_index = 0
	if path.size() > 1 and Vector2i(floori(spot.x), floori(spot.y)) == Vector2i(floori(path[0].x), floori(path[0].y)):
		path_index = 1
	path_goal = point
	repath_timer = 0.45

func _next_cell_is_open(target_point: Vector2) -> bool:
	var direction := target_point - spot
	var length := direction.length()
	if length < 0.001:
		return true
	var probe := spot + direction / length * minf(0.55, length)
	return not battle.is_solid(Vector2i(floori(probe.x), floori(probe.y)))

func _approach(point: Vector2, stop_dist: float, delta: float) -> bool:
	if spot.distance_to(point) <= stop_dist:
		return true
	var route_done := path.is_empty() or path_index >= path.size()
	var goal_moved := path_goal.distance_to(point) > 0.45
	if repath_timer <= 0.0 and (route_done or goal_moved):
		_set_path(point)
	var arrived := _step(delta)
	if not arrived:
		return false
	var to := point - spot
	var distance := to.length()
	if distance > stop_dist and _next_cell_is_open(point):
		var step := minf(distance - stop_dist, speed * delta)
		heading = atan2(to.x, to.y)
		spot += to / distance * step
		position = Iso.project(spot.x, spot.y)
	return spot.distance_to(point) <= stop_dist + 0.06

func _tick_move(delta: float) -> void:
	var point: Vector2 = order.get("point", spot)
	if spot.distance_to(point) > 0.1 and (path.is_empty() or path_index >= path.size()) and repath_timer <= 0.0:
		_set_path(point)
	if not _step(delta):
		return
	var to := point - spot
	var distance := to.length()
	if distance > 0.12 and _next_cell_is_open(point):
		var step := minf(distance, speed * delta)
		heading = atan2(to.x, to.y)
		spot += to / distance * step
		position = Iso.project(spot.x, spot.y)
		return
	path.clear()
	order = {}
	state = "idle"

func _tick_attack(delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.alive:
		_finish_attack()
		return
	var edge: float = battle.edge_distance(self, target)
	var reach := range_attack if range_attack > 1.0 else 0.3
	if edge > reach:
		var info: Array = battle.approach_info(target, spot, radius)
		_approach(info[0], float(info[1]), delta)
		if edge <= reach + 0.05 and not target is Unit:
			_face(target)
		return
	_face(target)
	if attack_timer <= 0.0:
		_strike()

func _strike() -> void:
	attack_timer = cooldown
	if anim.has_anim("attack"):
		anim.set_anim("attack", true)
		attack_anim_left = float(anim.ficha.get("anims", {}).get("attack", {}).get("n", 1)) / maxf(1.0, float(anim.ficha.get("anims", {}).get("attack", {}).get("fps", 1)))
	var damage: float = battle.compute_damage(self, target)
	var ranged := range_attack > 1.0
	battle.on_attack(self, target, ranged)
	target.take_damage(damage, self)

func _finish_attack() -> void:
	var was_auto := bool(order.get("auto", false))
	target = null
	path.clear()
	if was_auto or str(order.get("type", "")) == "attack":
		order = {}
		state = "idle"
	else:
		order = {}
		state = "idle"

func _face(other: Node2D) -> void:
	var p: Vector2 = other.pos_u() if other.has_method("pos_u") else spot
	var d := p - spot
	if d.length() > 0.01:
		heading = atan2(d.x, d.y)

func _tick_gather(delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.alive or not (target is ResourceNode):
		_find_source(gather_kind)
		return
	var node := target as ResourceNode
	var stop := radius + node.radius + 0.35
	if not _approach(node.pos_u(), stop, delta):
		return
	_face(node)
	var rate := 0.8
	var want := minf(rate * delta, carry_capacity - carry_amount)
	if want > 0.0 and node.alive:
		carry_amount += node.take(want)
		carry_kind = node.kind
		work_clock -= delta
		if work_clock <= 0.0:
			work_clock = 1.0
			Audio.sfx(_gather_sound(), 0.35)
	if carry_amount >= carry_capacity - 0.01 or not node.alive:
		_start_return()

func _gather_sound() -> String:
	match gather_kind:
		"m":
			return "sierra"
		"c":
			return "cosecha"
		"p":
			return "pico"
		"l":
			return "pico"
	return "golpe"

func _start_return() -> void:
	var drop: Node2D = battle.nearest_drop(team, carry_kind, spot)
	if drop == null:
		target = null
		state = "idle"
		return
	target = drop
	state = "return"
	path.clear()

func _tick_return(delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.alive or not (target is Building) or not (target as Building).complete:
		target = battle.nearest_drop(team, carry_kind, spot)
		if target == null:
			state = "idle"
			return
	var info: Array = battle.approach_info(target, spot, radius)
	if not _approach(info[0], float(info[1]), delta):
		return
	if carry_amount > 0.01:
		battle.add_resource(team, carry_kind, carry_amount)
		Audio.sfx("entrega", 0.35)
		carry_amount = 0.0
	var node: Node2D = battle.nearest_node(gather_kind, spot, 24.0)
	if node != null:
		target = node
		state = "gather"
		path.clear()
	else:
		target = null
		state = "idle"

func _tick_build(delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.alive or not (target is Building):
		order = {}
		target = null
		state = "idle"
		return
	var site := target as Building
	if site.complete:
		order = {}
		target = null
		state = "idle"
		return
	var info: Array = battle.approach_info(site, spot, radius)
	if not _approach(info[0], float(info[1]), delta):
		return
	_face(site)
	site.add_build(delta)
	work_clock -= delta
	if work_clock <= 0.0:
		work_clock = 0.9
		Audio.sfx("martillo", 0.3)

func _find_source(kind_wanted: String) -> void:
	var node: Node2D = battle.nearest_node(kind_wanted, spot, 30.0)
	if node != null:
		target = node
		state = "gather"
		path.clear()
	else:
		target = null
		state = "idle"

func order_move(point: Vector2, attack_move: bool = false) -> void:
	if not alive:
		return
	target = null
	order = {"type": "attack_move" if attack_move else "move", "point": point}
	_set_path(point)
	if path.is_empty():
		path = [point]
	state = "move"

func order_attack(enemy: Node2D) -> void:
	if not alive:
		return
	target = enemy
	order = {"type": "attack", "target": enemy}
	path.clear()
	state = "attack"

func order_gather(node: Node2D) -> void:
	if not alive or not is_worker:
		return
	target = node
	gather_kind = (node as ResourceNode).kind
	order = {"type": "gather", "target": node}
	path.clear()
	state = "gather"

func order_build(site: Node2D) -> void:
	if not alive or not is_worker:
		return
	target = site
	order = {"type": "build", "target": site}
	path.clear()
	state = "build"

func take_damage(amount: float, _attacker: Node2D = null) -> void:
	if not alive:
		return
	hp -= amount
	if hp <= 0.0:
		hp = 0.0
		die()
	else:
		queue_redraw()

func die() -> void:
	if not alive:
		return
	alive = false
	state = "dead"
	selected = false
	path.clear()
	if anim.has_anim("die"):
		anim.set_anim("die", true)
	battle.on_unit_died(self)
	var tween := create_tween()
	tween.tween_interval(1.2)
	tween.tween_callback(queue_free)

func set_selected(value: bool) -> void:
	selected = value
	queue_redraw()

func _draw() -> void:
	if selected and alive:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
		draw_arc(Vector2.ZERO, radius * Iso.PPU + 7.0, 0.0, TAU, 32, Style.RING, 2.6, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if alive and hp < max_hp:
		var width := 34.0
		var y := -anim.anchor_y - 8.0
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		draw_rect(Rect2(-width * 0.5 - 1.0, y - 1.0, width + 2.0, 6.0), Color(0.05, 0.03, 0.02, 0.85))
		draw_rect(Rect2(-width * 0.5, y, width * ratio, 4.0), Color("8fd18a").lerp(Color("e47a6a"), 1.0 - ratio))
	if carry_amount > 0.5 and alive:
		var y2 := -anim.anchor_y - 16.0
		var color := Color("e8c86a")
		if carry_kind == "m":
			color = Color("c99a5b")
		elif carry_kind == "p":
			color = Color("b8b8b8")
		elif carry_kind == "l":
			color = Color("dfe6ee")
		draw_circle(Vector2(0.0, y2), 4.0, color)
