class_name Unit
extends Node2D

signal died(unit: Unit)
signal attacked(attacker: Unit, target: Node2D, ranged: bool)

enum State { IDLE, MOVE, ATTACK, GATHER, RETURN, BUILD, DEAD }
enum Order { NONE, MOVE, ATTACK_MOVE, ATTACK, GATHER, BUILD }

const GATHER_RATE := 0.8
const BASE_CARRY_CAPACITY := 10.0
const MELEE_REACH := 0.3
const RANGED_THRESHOLD := 1.0
const ARRIVE_DISTANCE := 0.12
const THINK_INTERVAL := 0.3
const REPATH_INTERVAL := 0.45
const GOAL_MOVE_THRESHOLD := 0.45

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
var carry_capacity := BASE_CARRY_CAPACITY
var gather_kind := "m"
var state: State = State.IDLE
var order: Order = Order.NONE
var order_auto := false
var order_point := Vector2.ZERO
var resume_attack_move := false
var last_spot := Vector2.ZERO
var stale_time := 0.0
var target: Node2D = null
var spot := Vector2.ZERO
var path: Array[Vector2] = []
var path_index := 0
var path_goal := Vector2(1e9, 1e9)
var heading := 0.0
var attack_timer := 0.0
var attack_anim_left := 0.0
var think_timer := 0.0
var repath_timer := 0.0
var work_clock := 0.0
var selected := false
var alive := true
var stunned := false
var anim: SheetAnim
var _sprite: Sprite2D

func setup(owner_battle: BattleScreen, type_name: String, team_id: int, point: Vector2) -> void:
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
	heading = battle.rng.randf() * TAU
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
	if state == State.DEAD:
		anim.advance(delta, heading)
		return
	if not alive:
		return
	if stunned:
		state = State.IDLE
		order = Order.NONE
		order_auto = false
		target = null
		path.clear()
		attack_anim_left = 0.0
		_animate(delta)
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	think_timer -= delta
	repath_timer -= delta
	attack_anim_left = maxf(0.0, attack_anim_left - delta)
	if state == State.MOVE:
		if spot.distance_to(last_spot) > 0.04:
			last_spot = spot
			stale_time = 0.0
		else:
			stale_time += delta
	if is_military() and think_timer <= 0.0 and (state == State.IDLE or (state == State.MOVE and order == Order.ATTACK_MOVE)):
		think_timer = THINK_INTERVAL
		var enemy: Node2D = battle.find_enemy_near(team, spot, sight)
		if enemy != null:
			_begin_attack(enemy, true)
	match state:
		State.MOVE:
			_tick_move(delta)
		State.ATTACK:
			_tick_attack(delta)
		State.GATHER:
			_tick_gather(delta)
		State.RETURN:
			_tick_return(delta)
		State.BUILD:
			_tick_build(delta)
		_:
			pass
	_animate(delta)

func _animate(delta: float) -> void:
	var want := "idle"
	if state == State.MOVE or state == State.RETURN:
		want = "walk"
	elif state == State.ATTACK:
		if attack_anim_left > 0.0 and anim.has_anim("attack"):
			want = "attack"
		elif atk <= 0.0 and anim.has_anim("walk"):
			want = "walk"
	elif state == State.GATHER or state == State.BUILD:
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
	repath_timer = REPATH_INTERVAL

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
	var goal_moved := path_goal.distance_to(point) > GOAL_MOVE_THRESHOLD
	var same_cell := Vector2i(floori(spot.x), floori(spot.y)) == Vector2i(floori(point.x), floori(point.y))
	if repath_timer <= 0.0 and (route_done or goal_moved) and not same_cell:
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

func _finish_order() -> void:
	var resume := order == Order.ATTACK and order_auto and resume_attack_move
	path.clear()
	target = null
	order = Order.NONE
	order_auto = false
	resume_attack_move = false
	state = State.IDLE
	if resume:
		order = Order.ATTACK_MOVE
		_set_path(order_point)
		if not path.is_empty():
			state = State.MOVE
			last_spot = spot
			stale_time = 0.0

func _tick_move(delta: float) -> void:
	if (path.is_empty() or path_index >= path.size()) and repath_timer <= 0.0:
		_set_path(order_point)
	var arrived := _step(delta)
	if arrived:
		var to := order_point - spot
		var distance := to.length()
		if distance > ARRIVE_DISTANCE and _next_cell_is_open(order_point):
			var step := minf(distance - ARRIVE_DISTANCE, speed * delta)
			heading = atan2(to.x, to.y)
			spot += to / distance * step
			position = Iso.project(spot.x, spot.y)
	if spot.distance_to(order_point) <= ARRIVE_DISTANCE or stale_time > 0.6:
		_finish_order()

func _begin_attack(enemy: Node2D, automatic: bool) -> void:
	resume_attack_move = automatic and order == Order.ATTACK_MOVE
	target = enemy
	order = Order.ATTACK
	order_auto = automatic
	path.clear()
	state = State.ATTACK

func _tick_attack(delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.alive:
		_finish_order()
		return
	var edge: float = battle.edge_distance(self, target)
	var reach := range_attack if range_attack > RANGED_THRESHOLD else MELEE_REACH
	if edge > reach:
		var info: Array = battle.approach_info(target, spot, radius)
		_approach(info[0], float(info[1]), delta)
		if edge <= reach + 0.05 and not (target is Unit):
			_face(target)
		return
	_face(target)
	if attack_timer <= 0.0:
		_strike()

func _strike() -> void:
	attack_timer = cooldown
	if anim.has_anim("attack"):
		anim.set_anim("attack", true)
		var attack_anim: Dictionary = anim.ficha.get("anims", {}).get("attack", {})
		attack_anim_left = float(attack_anim.get("n", 1)) / maxf(1.0, float(attack_anim.get("fps", 1)))
	var ranged := range_attack > RANGED_THRESHOLD
	attacked.emit(self, target, ranged)
	target.take_damage(Combat.damage(self, target), self)

func _face(other: Node2D) -> void:
	var point: Vector2 = other.pos_u() if other.has_method("pos_u") else spot
	var delta_pos := point - spot
	if delta_pos.length() > 0.01:
		heading = atan2(delta_pos.x, delta_pos.y)

func _tick_gather(delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.alive or not (target is ResourceNode):
		_find_source(gather_kind)
		return
	var node := target as ResourceNode
	if carry_amount > 0.01 and carry_kind != node.kind:
		_start_return()
		return
	if not _approach(node.pos_u(), radius + node.radius + 0.35, delta):
		return
	_face(node)
	var want := minf(GATHER_RATE * delta, carry_capacity - carry_amount)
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
		state = State.IDLE
		return
	target = drop
	state = State.RETURN
	path.clear()

func _tick_return(delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.alive or not (target is Building) or not (target as Building).complete:
		target = battle.nearest_drop(team, carry_kind, spot)
		if target == null:
			state = State.IDLE
			return
	var info: Array = battle.approach_info(target, spot, radius)
	if not _approach(info[0], float(info[1]), delta):
		return
	if carry_amount > 0.01:
		battle.add_resource(team, carry_kind, carry_amount)
		Audio.sfx("entrega", 0.35)
		carry_amount = 0.0
	var node: ResourceNode = battle.nearest_node(gather_kind, spot, 24.0)
	if node != null:
		target = node
		state = State.GATHER
		path.clear()
	else:
		target = null
		state = State.IDLE

func _tick_build(delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.alive or not (target is Building):
		_finish_order()
		return
	var site := target as Building
	if site.complete:
		_finish_order()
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
		state = State.GATHER
		path.clear()
	else:
		target = null
		state = State.IDLE

func order_move(point: Vector2, attack_move: bool = false) -> void:
	if not alive:
		return
	target = null
	order = Order.ATTACK_MOVE if attack_move else Order.MOVE
	order_auto = false
	order_point = point
	_set_path(point)
	state = State.MOVE
	last_spot = spot
	stale_time = 0.0

func order_attack(enemy: Node2D) -> void:
	if not alive:
		return
	_begin_attack(enemy, false)

func order_gather(node: Node2D) -> void:
	if not alive or not is_worker:
		return
	target = node
	gather_kind = (node as ResourceNode).kind
	order = Order.GATHER
	path.clear()
	state = State.GATHER

func order_build(site: Node2D) -> void:
	if not alive or not is_worker:
		return
	target = site
	order = Order.BUILD
	path.clear()
	state = State.BUILD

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
	state = State.DEAD
	order = Order.NONE
	selected = false
	path.clear()
	if anim.has_anim("die"):
		anim.set_anim("die", true)
	died.emit(self)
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
