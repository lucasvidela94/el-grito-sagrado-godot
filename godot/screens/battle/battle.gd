class_name BattleScreen
extends Control

const WOOD_KINDS := {
	"pampa": ["algarrobo", "ombu", "sauce", "tala", "frutal", "lena"],
	"patagonia": ["lenga", "pehuen", "calafate", "lena", "cardon"],
	"andes": ["pehuen", "lenga", "lena", "cardon"],
	"litoral": ["sauce", "algarrobo", "tala", "frutal", "lena"],
}
const FOOD_KINDS := {
	"pampa": ["frutal", "calafate", "algarrobo"],
	"patagonia": ["calafate", "frutal"],
	"andes": ["frutal", "calafate"],
	"litoral": ["frutal", "calafate"],
}

var scenario: Scenario = Scenario.new()
var map_size := 76
var world: Node2D
var entities: Node2D
var overlay: WorldOverlay
var terrain: Terrain
var camera: BattleCamera
var hud: Hud
var grid: BattleGrid
var economy: Economy = Economy.new()
var waves: WaveDirector = WaveDirector.new()
var units: Array[Unit] = []
var dying: Array[Unit] = []
var buildings: Array[Building] = []
var nodes: Array[ResourceNode] = []
var selected_units: Array[Unit] = []
var selected_building: Building = null
var player_camp: Building = null
var enemy_camp: Building = null
var player_base := Vector2.ZERO
var enemy_base := Vector2.ZERO
var running := false
var paused := false
var finished := false
var elapsed := 0.0
var stats := {"kills": 0, "losses": 0, "built": 0}
var _rng := RandomNumberGenerator.new()
var _biome := "pampa"

var dragging := false
var drag_start := Vector2.ZERO
var drag_now := Vector2.ZERO
var drag_moved := false
var drag_layer: Control

var placing := ""
var ghost: Sprite2D
var ghost_cell := Vector2i.ZERO
var ghost_valid := false

func build(args: Dictionary) -> void:
	var scenario_arg: Variant = args.get("scenario")
	if scenario_arg is Scenario:
		scenario = scenario_arg
	else:
		scenario = Scenarios.skirmish(0)
	map_size = scenario.map_size
	_biome = scenario.biome
	_rng.seed = scenario.seed_value
	var backdrop := ColorRect.new()
	backdrop.color = Style.BG
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	world = Node2D.new()
	add_child(world)
	terrain = Terrain.create(map_size, map_size, scenario.seed_value, _biome)
	world.add_child(terrain)
	entities = Node2D.new()
	entities.y_sort_enabled = true
	world.add_child(entities)
	overlay = WorldOverlay.new()
	overlay.z_index = 50
	world.add_child(overlay)
	camera = BattleCamera.new()
	camera.zoom = Vector2(0.62, 0.62)
	world.add_child(camera)
	camera.make_current()
	ghost = Sprite2D.new()
	ghost.z_index = 60
	ghost.visible = false
	world.add_child(ghost)
	grid = BattleGrid.new(map_size)
	var drag_canvas := CanvasLayer.new()
	drag_canvas.layer = 5
	add_child(drag_canvas)
	drag_layer = Control.new()
	drag_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	drag_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_canvas.add_child(drag_layer)
	drag_layer.draw.connect(_draw_drag_box)
	hud = Hud.new()
	add_child(hud)
	hud.setup(self, scenario)
	waves.configure(scenario.enemy)
	_place_initial_content()
	camera.configure(float(map_size), Iso.project(player_base.x, player_base.y))
	if bool(args.get("auto_start", false)):
		_begin()
		if bool(args.get("demo", false)):
			_dev_demo()
	else:
		hud.show_briefing(_begin)

func _dev_demo() -> void:
	await get_tree().create_timer(0.5).timeout
	var workers: Array = []
	var military: Array = []
	for candidate in units:
		if not is_instance_valid(candidate):
			continue
		var unit := candidate as Unit
		if unit.team != 1:
			continue
		if unit.is_worker:
			workers.append(unit)
		elif unit.is_military():
			military.append(unit)
	var kinds: Array[String] = ["m", "c", "m", "c"]
	for i in mini(workers.size(), kinds.size()):
		var node := nearest_node(kinds[i], player_base, 30.0)
		if node != null:
			(workers[i] as Unit).order_gather(node)
	if not workers.is_empty():
		_select_units(workers)
	for candidate in military:
		(candidate as Unit).order_move(enemy_base + Vector2(0.0, 2.5), true)

func _begin() -> void:
	hud.close_modal()
	running = true
	Audio.play_music(scenario.music)
	Audio.sfx("objetivo", 0.7)
	hud.show_banner(scenario.objective, 3.2)

func is_solid(cell: Vector2i) -> bool:
	return grid.is_solid(cell)

func find_path(from: Vector2, to: Vector2) -> Array[Vector2]:
	return grid.find_path(from, to)

func _can_place(top_left: Vector2i, footprint: int) -> bool:
	return grid.can_place(top_left, footprint)

func _block_footprint(building: Building) -> void:
	grid.block_rect(Rect2i(building.cell.x, building.cell.y, building.size, building.size), building)

func _unblock_footprint(building: Building) -> void:
	grid.unblock_rect(Rect2i(building.cell.x, building.cell.y, building.size, building.size), building)

func team_color(team_id: int) -> Color:
	if team_id == 1:
		return scenario.player.color
	return scenario.enemy.color

func extra_trains(team_id: int, type_key: String) -> Array:
	if team_id != 1:
		return []
	return scenario.player.trains.get(type_key, [])

func _create_building(team_id: int, type_key: String, top_left: Vector2i, built: bool) -> Building:
	var building := Building.new()
	building.setup(self, type_key, team_id, top_left, built)
	entities.add_child(building)
	_block_footprint(building)
	buildings.append(building)
	return building

func _spawn_unit(team_id: int, type_key: String, point: Vector2) -> Unit:
	var unit := Unit.new()
	unit.setup(self, type_key, team_id, point)
	entities.add_child(unit)
	units.append(unit)
	return unit

func _spawn_node(type_key: String, point: Vector2) -> ResourceNode:
	if not GameData.nodes.has(type_key):
		return null
	var node := ResourceNode.new()
	node.setup(self, type_key, point)
	entities.add_child(node)
	grid.block(node.cell, node)
	nodes.append(node)
	return node

func _place_initial_content() -> void:
	var size_f := float(map_size)
	player_base = Vector2(floorf(size_f * 0.26), floorf(size_f * 0.74))
	enemy_base = Vector2(floorf(size_f * 0.74), floorf(size_f * 0.26))
	economy.set_wallet(1, scenario.player.resources)
	economy.set_wallet(2, scenario.enemy.resources)
	_spawn_base(1, player_base, scenario.player)
	_spawn_base(2, enemy_base, scenario.enemy)
	_scatter_wild()
	for type_key in scenario.player.units:
		_spawn_unit(1, type_key, player_base + Vector2(-1.6 + _rng.randf_range(-1.6, 1.6), 4.6 + _rng.randf_range(-0.8, 1.4)))
	for type_key in scenario.enemy.units:
		_spawn_unit(2, type_key, enemy_base + Vector2(-1.4 + _rng.randf_range(-1.6, 1.6), 4.4 + _rng.randf_range(-0.8, 1.2)))

func _spawn_base(team_id: int, center: Vector2, side: Scenario.Side) -> void:
	for i in side.buildings.size():
		var type_key := side.buildings[i]
		if not GameData.has_building(type_key):
			continue
		var def: BuildingDef = GameData.building(type_key)
		var footprint := def.size
		var top_left := Vector2i.ZERO
		if i == 0:
			top_left = Vector2i(int(center.x) - footprint / 2, int(center.y) - footprint / 2)
		else:
			var offsets: Array[Vector2i] = [Vector2i(4, 2), Vector2i(3, -1), Vector2i(-2, 5), Vector2i(-4, 1), Vector2i(-1, -3), Vector2i(2, 5), Vector2i(-5, 3)]
			var candidate := top_left
			var offset := offsets[(i - 1) % offsets.size()]
			var rings := 0
			while rings < 4:
				var spot := center + Vector2(offset.x, offset.y) + Vector2(rings * 2, 0)
				var tl := Vector2i(int(spot.x) - footprint / 2, int(spot.y) - footprint / 2)
				var ok := true
				for dz in footprint:
					for dx in footprint:
						if is_solid(tl + Vector2i(dx, dz)):
							ok = false
				if ok:
					candidate = tl
					break
				rings += 1
				if rings >= 4:
					candidate = Vector2i(-1, -1)
			if candidate.x < 0:
				continue
			top_left = candidate
		var building := _create_building(team_id, type_key, top_left, true)
		if i == 0:
			if team_id == 1:
				player_camp = building
			else:
				enemy_camp = building

func _scatter_wild() -> void:
	var wood_list: Array = WOOD_KINDS.get(_biome, WOOD_KINDS["pampa"])
	var food_list: Array = FOOD_KINDS.get(_biome, FOOD_KINDS["pampa"])
	for base_pos in [player_base, enemy_base]:
		for i in 7:
			_place_near(str(wood_list[i % wood_list.size()]), base_pos, 7.0, 13.0)
		for i in 4:
			_place_near(str(food_list[i % food_list.size()]), base_pos, 6.0, 12.0)
		for i in 3:
			_place_near("piedra", base_pos, 9.0, 15.0)
		if base_pos == player_base:
			_place_near("plata", base_pos, 8.0, 14.0)
	for i in 70:
		_place_random(str(wood_list[_rng.randi() % wood_list.size()]))
	for i in 22:
		_place_random(str(food_list[_rng.randi() % food_list.size()]))
	for i in 10:
		_place_random("piedra")
	for i in 4:
		_place_random("plata")

func _place_near(type_key: String, center: Vector2, min_radius: float, max_radius: float) -> void:
	for attempt in 12:
		var angle := _rng.randf() * TAU
		var dist := _rng.randf_range(min_radius, max_radius)
		var point := center + Vector2(cos(angle) * dist, sin(angle) * dist)
		var cell := Vector2i(floori(point.x), floori(point.y))
		if grid.in_bounds(cell) and not is_solid(cell):
			_spawn_node(type_key, Vector2(cell.x + 0.5, cell.y + 0.5))
			return

func _place_random(type_key: String) -> void:
	for attempt in 10:
		var cell := Vector2i(_rng.randi_range(2, map_size - 3), _rng.randi_range(2, map_size - 3))
		if is_solid(cell):
			continue
		if absf(float(cell.x) - player_base.x) + absf(float(cell.y) - player_base.y) < 11.0:
			continue
		if absf(float(cell.x) - enemy_base.x) + absf(float(cell.y) - enemy_base.y) < 11.0:
			continue
		_spawn_node(type_key, Vector2(cell.x + 0.5, cell.y + 0.5))
		return

func edge_distance(attacker: Node2D, target: Node2D) -> float:
	var tap: Vector2 = attacker.pos_u()
	if target is Building:
		return (target as Building).edge_distance(tap)
	if target is ResourceNode:
		return (target as ResourceNode).edge_distance(tap)
	if target is Unit:
		return maxf(0.0, tap.distance_to((target as Unit).spot) - (attacker as Unit).radius - (target as Unit).radius)
	return 999.0

func approach_info(target: Node2D, from: Vector2, mover_radius: float) -> Array:
	if target is Building:
		var building := target as Building
		var rect := building.footprint_rect()
		var closest := Vector2(clampf(from.x, rect.position.x, rect.end.x), clampf(from.y, rect.position.y, rect.end.y))
		var out_dir := from - closest
		if out_dir.length() < 0.05:
			out_dir = from - building.pos_u()
		out_dir = out_dir.normalized()
		return [closest + out_dir * (mover_radius + 0.35), 0.12]
	if target is ResourceNode:
		var node := target as ResourceNode
		return [node.pos_u(), mover_radius + node.radius + 0.35]
	if target is Unit:
		var unit := target as Unit
		return [unit.spot, mover_radius + unit.radius + 0.25]
	return [from, 0.0]

func find_enemy_near(team_id: int, point: Vector2, radius: float) -> Node2D:
	var best: Node2D = null
	var best_d := 1e9
	for candidate in units:
		if not is_instance_valid(candidate):
			continue
		var unit := candidate as Unit
		if not unit.alive or unit.team == team_id:
			continue
		var d := maxf(0.0, point.distance_to(unit.spot) - unit.radius) - radius * 0.35
		if d <= radius and d < best_d:
			best_d = d
			best = unit
	if best != null:
		return best
	for candidate in buildings:
		if not is_instance_valid(candidate):
			continue
		var building := candidate as Building
		if not building.alive or building.team == team_id:
			continue
		var edge := building.edge_distance(point)
		if edge <= radius and edge < best_d:
			best_d = edge
			best = building
	return best

func nearest_drop(team_id: int, kind: String, from: Vector2) -> Building:
	var best: Building = null
	var best_d := 1e9
	for candidate in buildings:
		if not is_instance_valid(candidate):
			continue
		var building := candidate as Building
		if not building.alive or building.team != team_id or not building.complete:
			continue
		if not building.drop_kinds.contains(kind):
			continue
		var d := building.edge_distance(from)
		if d < best_d:
			best_d = d
			best = building
	return best

func nearest_node(kind: String, from: Vector2, max_dist: float) -> ResourceNode:
	var best: ResourceNode = null
	var best_d := max_dist
	for candidate in nodes:
		if not is_instance_valid(candidate):
			continue
		var node := candidate as ResourceNode
		if not node.alive or node.kind != kind:
			continue
		var d := maxf(0.0, from.distance_to(node.spot) - node.radius)
		if d < best_d:
			best_d = d
			best = node
	return best

func release_node(node: ResourceNode) -> void:
	nodes.erase(node)
	grid.unblock(node.cell, node)

func add_resource(team_id: int, kind: String, amount: float) -> void:
	economy.add(team_id, kind, amount)

func can_afford(team_id: int, cost: Dictionary) -> bool:
	return economy.can_afford(team_id, cost)

func pay(team_id: int, cost: Dictionary) -> void:
	economy.pay(team_id, cost)

func pop_cap(team_id: int) -> int:
	var total := 0
	for building in buildings:
		if is_instance_valid(building) and building.alive and building.team == team_id and building.complete:
			total += building.def.pop
	return mini(total, 50)

func pop_used(team_id: int) -> int:
	var total := 0
	for unit in units:
		if is_instance_valid(unit) and unit.alive and unit.team == team_id:
			total += unit.def.pop
	for building in buildings:
		if is_instance_valid(building) and building.alive and building.team == team_id:
			for queued in building.queue:
				total += GameData.unit(queued).pop
	return total

func has_pop_room(team_id: int, unit_type: String) -> bool:
	return pop_used(team_id) + GameData.unit(unit_type).pop <= pop_cap(team_id)

func compute_damage(attacker: Node2D, target: Node2D) -> float:
	return Combat.damage(attacker, target)

func on_attack(attacker: Node2D, _target: Node2D, ranged: bool) -> void:
	if ranged:
		var sound := "flecha"
		if attacker is Building:
			sound = "fusil"
		elif attacker is Unit:
			var cls := (attacker as Unit).def.klass
			if cls == "art":
				sound = "canon"
			elif (attacker as Unit).def.projectile == "bala":
				sound = "fusil"
		Audio.sfx(sound, 0.45, _rng.randf_range(0.92, 1.08))
	else:
		Audio.sfx("sable" if _rng.randf() < 0.5 else "golpe", 0.4, _rng.randf_range(0.9, 1.12))

func on_unit_died(unit: Unit) -> void:
	selected_units.erase(unit)
	units.erase(unit)
	dying.append(unit)
	if unit.team == 1:
		stats.losses = int(stats.losses) + 1
	else:
		stats.kills = int(stats.kills) + 1
	Audio.sfx("caido", 0.35, _rng.randf_range(0.9, 1.1))
	if finished or player_camp == null or enemy_camp == null:
		return

func on_building_died(building: Building) -> void:
	_unblock_footprint(building)
	buildings.erase(building)
	if selected_building == building:
		selected_building = null
	Audio.sfx("derrumbe", 0.6)
	if building == enemy_camp:
		_finish(true)
	elif building == player_camp:
		_finish(false)

func on_building_completed(building: Building) -> void:
	if building.team == 1:
		stats.built = int(stats.built) + 1
	Audio.sfx("construido", 0.6)

func spawn_trained(building: Building, unit_type: String) -> void:
	var rect := building.footprint_rect()
	var preferred := Vector2(rect.position.x + rect.size.x * 0.5, rect.end.y + 0.6)
	var spot: Vector2 = grid.free_spot_near(rect, preferred)
	var unit := _spawn_unit(building.team, unit_type, spot)
	unit.heading = 0.0
	Audio.sfx("listo", 0.45)

func queue_unit(building: Building, unit_type: String) -> void:
	if building == null or not is_instance_valid(building) or not building.alive or not building.complete:
		return
	if building.queue.size() >= 5:
		hud.show_banner("La cola está llena", 1.6)
		return
	var def: UnitDef = GameData.unit(unit_type)
	if not can_afford(1, def.cost):
		Audio.sfx("error", 0.5)
		hud.show_banner("No hay recursos suficientes", 1.6)
		return
	if not has_pop_room(1, unit_type):
		Audio.sfx("error", 0.5)
		hud.show_banner("Hace falta más lugar para vivir: construí ranchos", 2.2)
		return
	pay(1, def.cost)
	building.queue.append(unit_type)
	Audio.sfx("elegir", 0.5)
	hud.refresh(0.0)

func start_placement(type_key: String) -> void:
	if not running or paused or finished:
		return
	var def: BuildingDef = GameData.building(type_key)
	if not can_afford(1, def.cost):
		Audio.sfx("error", 0.5)
		hud.show_banner("No hay recursos suficientes", 1.6)
		return
	placing = type_key
	var frame: Dictionary = SheetAnim.still_frame(def.sprite_key)
	ghost.texture = frame.get("texture")
	ghost.offset = frame.get("offset", Vector2.ZERO)
	ghost.visible = true
	ghost_cell = Vector2i(int(player_base.x), int(player_base.y))
	ghost_valid = false
	_update_ghost()

func _cancel_placement() -> void:
	placing = ""
	ghost.visible = false

func _update_ghost() -> void:
	if placing == "":
		return
	var def: BuildingDef = GameData.building(placing)
	var footprint := def.size
	var world_u := _mouse_world()
	var center := Vector2i(floori(world_u.x), floori(world_u.y))
	ghost_cell = center - Vector2i(footprint / 2, footprint / 2)
	ghost_valid = _can_place(ghost_cell, footprint)
	ghost.position = Iso.project(ghost_cell.x + footprint * 0.5, ghost_cell.y + footprint * 0.5)
	ghost.modulate = Color(0.62, 1.0, 0.62, 0.82) if ghost_valid else Color(1.0, 0.42, 0.38, 0.78)

func _try_place(keep: bool) -> void:
	if placing == "":
		return
	_update_ghost()
	if not ghost_valid:
		Audio.sfx("error", 0.5)
		return
	var type_key := placing
	var def: BuildingDef = GameData.building(type_key)
	if not can_afford(1, def.cost):
		Audio.sfx("error", 0.5)
		_cancel_placement()
		return
	pay(1, def.cost)
	var site := _create_building(1, type_key, ghost_cell, false)
	Audio.sfx("martillo", 0.7)
	for unit in selected_units:
		if unit.is_worker:
			unit.order_build(site)
	if not keep:
		_cancel_placement()

func refresh_ghost_visual() -> void:
	_update_ghost()

func _spawn_wave() -> void:
	if finished or enemy_camp == null or not waves.active():
		return
	var alive_enemies := 0
	for unit in units:
		if is_instance_valid(unit) and unit.alive and unit.team == 2:
			alive_enemies += 1
	if alive_enemies > 40:
		return
	var count := waves.consume_count()
	var target_point: Vector2 = player_camp.pos_u() if player_camp != null else player_base
	for i in count:
		var type_key := waves.next_unit(_rng)
		var spot := enemy_base + Vector2(-2.0 + i * 0.9, 4.6 + _rng.randf_range(-0.6, 0.8))
		var unit := _spawn_unit(2, type_key, spot)
		unit.order_move(target_point + Vector2(_rng.randf_range(-2.0, 2.0), _rng.randf_range(-2.0, 2.0)), true)
	Audio.sfx("alarma", 0.65)
	hud.show_banner("¡Ataque enemigo!", 2.6)

func _finish(win: bool) -> void:
	if finished:
		return
	finished = true
	running = false
	_cancel_placement()
	_clear_selection()
	Audio.play_music("triunfo" if win else "derrota")
	Audio.sfx("victoria" if win else "derrumbe", 0.8)
	var text := scenario.victory_text if win else scenario.defeat_text
	var minutes := int(elapsed) / 60
	var seconds := int(elapsed) % 60
	var rows: Array = [
		["Tiempo", "%d:%02d" % [minutes, seconds]],
		["Unidades perdidas", str(int(stats.losses))],
		["Bajas enemigas", str(int(stats.kills))],
		["Edificios construidos", str(int(stats.built))],
		["Recursos recolectados", str(int(economy.total_gathered))],
	]
	var is_campaign := scenario.is_campaign()
	var primary_label := "Volver a la campaña" if is_campaign else "Jugar otra vez"
	var on_primary := func() -> void:
		if is_campaign:
			Navigator.go("campaign")
		else:
			Navigator.go("battle", {"scenario": Scenarios.skirmish(scenario.difficulty)})
	hud.show_result(win, text, {"rows": rows}, primary_label, on_primary, func() -> void: Navigator.go("main_menu"))

func toggle_pause() -> void:
	if not running or finished:
		return
	if paused:
		_resume()
		return
	paused = true
	hud.show_pause(_resume, func() -> void: Navigator.go("main_menu"))

func _resume() -> void:
	paused = false
	hud.close_modal()

func _on_escape() -> void:
	if finished:
		return
	if placing != "":
		_cancel_placement()
	elif paused:
		_resume()
	elif not hud.is_modal_open():
		toggle_pause()

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		_on_escape()

func _mouse_world() -> Vector2:
	return Iso.unproject(world.get_local_mouse_position())

func _screen_to_world(screen_pos: Vector2) -> Vector2:
	var local := world.get_global_transform_with_canvas().affine_inverse() * screen_pos
	return Iso.unproject(local)

func _unhandled_input(event: InputEvent) -> void:
	if not running or finished or paused or hud.is_modal_open():
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_WHEEL_UP and button.pressed:
			_zoom_camera(1.1)
			return
		if button.button_index == MOUSE_BUTTON_WHEEL_DOWN and button.pressed:
			_zoom_camera(1.0 / 1.1)
			return
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				if placing != "":
					_try_place(button.shift_pressed)
					return
				dragging = true
				drag_start = button.position
				drag_now = button.position
				drag_moved = false
			elif dragging:
				dragging = false
				if drag_moved and drag_start.distance_to(drag_now) > 12.0:
					_box_select(Rect2(drag_start, drag_now - drag_start).abs(), button.shift_pressed)
				elif not drag_moved:
					_click_select(button.position, button.shift_pressed)
				drag_layer.queue_redraw()
			return
		if button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
			if placing != "":
				_cancel_placement()
			else:
				_issue_order(_mouse_world())
			return
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if dragging:
			drag_now = motion.position
			if drag_start.distance_to(drag_now) > 10.0:
				drag_moved = true
			drag_layer.queue_redraw()
		elif placing != "":
			_update_ghost()

func _draw_drag_box() -> void:
	if not dragging or not drag_moved:
		return
	var rect := Rect2(drag_start, drag_now - drag_start).abs()
	drag_layer.draw_rect(rect, Color(0.72, 0.95, 0.62, 0.14), true)
	drag_layer.draw_rect(rect, Color(0.82, 1.0, 0.72, 0.85), false, 1.6)

func _zoom_camera(factor: float) -> void:
	camera.zoom_by(factor)

func focus_camera(world_px: Vector2) -> void:
	camera.focus(world_px)

func _update_camera(delta: float) -> void:
	camera.pan_from_keys(delta)

func pick_entity(point: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d := 1e9
	for candidate in units:
		if not is_instance_valid(candidate):
			continue
		var unit := candidate as Unit
		if not unit.alive:
			continue
		var d := point.distance_to(unit.spot)
		if d <= unit.radius + 0.5 and d < best_d:
			best_d = d
			best = unit
	if best != null:
		return best
	for candidate in buildings:
		if not is_instance_valid(candidate):
			continue
		var building := candidate as Building
		if building.alive and building.footprint_rect().grow(0.2).has_point(point):
			return building
	for candidate in nodes:
		if not is_instance_valid(candidate):
			continue
		var node := candidate as ResourceNode
		if node.alive and point.distance_to(node.spot) <= node.radius + 0.35:
			return node
	return null

func _clear_selection() -> void:
	for candidate in selected_units:
		if is_instance_valid(candidate):
			(candidate as Unit).set_selected(false)
	selected_units.clear()
	if selected_building != null and is_instance_valid(selected_building):
		selected_building.set_selected(false)
	selected_building = null
	hud.refresh(0.0)

func _select_units(list: Array, add: bool = false) -> void:
	if not add:
		_clear_selection()
	else:
		if selected_building != null and is_instance_valid(selected_building):
			selected_building.set_selected(false)
			selected_building = null
	for candidate in list:
		var unit := candidate as Unit
		if not selected_units.has(unit):
			selected_units.append(unit)
			unit.set_selected(true)
	hud.refresh(0.0)

func _select_building(building: Building) -> void:
	_clear_selection()
	selected_building = building
	building.set_selected(true)
	hud.refresh(0.0)

func _click_select(screen_pos: Vector2, add: bool) -> void:
	var picked := pick_entity(_screen_to_world(screen_pos))
	if picked is Unit and (picked as Unit).team == 1:
		var unit := picked as Unit
		if add and selected_units.has(unit):
			selected_units.erase(unit)
			unit.set_selected(false)
			hud.refresh(0.0)
		elif add:
			_select_units([unit], true)
		else:
			_select_units([unit])
		Audio.sfx("elegir", 0.45)
	elif picked is Building and (picked as Building).team == 1:
		_select_building(picked as Building)
		Audio.sfx("elegir", 0.45)
	else:
		_clear_selection()

func _box_select(rect: Rect2, add: bool) -> void:
	var found: Array = []
	for candidate in units:
		if not is_instance_valid(candidate):
			continue
		var unit := candidate as Unit
		if not unit.alive or unit.team != 1:
			continue
		var screen := unit.get_global_transform_with_canvas().origin
		if rect.has_point(screen):
			found.append(unit)
	if not found.is_empty():
		_select_units(found, add)
		Audio.sfx("elegir", 0.45)
	elif not add:
		_clear_selection()

func _move_point(base: Vector2) -> Vector2:
	var cell := Vector2i(floori(base.x), floori(base.y))
	if is_solid(cell):
		var open := grid.nearest_open(cell)
		if open.x >= 0:
			return Vector2(open.x + 0.5, open.y + 0.5)
	return Vector2(clampf(base.x, 0.6, float(map_size) - 0.6), clampf(base.y, 0.6, float(map_size) - 0.6))

func _move_group(list: Array, base: Vector2) -> void:
	var count := list.size()
	var columns := int(ceil(sqrt(float(count))))
	var rows := int(ceil(float(count) / float(columns)))
	var anchor := _move_point(base)
	var spacing := 0.95
	for i in count:
		var unit := list[i] as Unit
		var col := i % columns
		var row_i := i / columns
		var point := Vector2(anchor.x + (col - (columns - 1) * 0.5) * spacing, anchor.y + (row_i - (rows - 1) * 0.5) * spacing)
		if is_solid(Vector2i(floori(point.x), floori(point.y))):
			point = anchor
		point.x = clampf(point.x, 0.6, float(map_size) - 0.6)
		point.y = clampf(point.y, 0.6, float(map_size) - 0.6)
		unit.order_move(point)

func _issue_order(point: Vector2) -> void:
	if selected_units.is_empty():
		return
	var picked := pick_entity(point)
	var workers: Array = []
	var others: Array = []
	for candidate in selected_units:
		var unit := candidate as Unit
		if unit.is_worker:
			workers.append(unit)
		else:
			others.append(unit)
	if picked is Unit and (picked as Unit).team != 1:
		for candidate in selected_units:
			(candidate as Unit).order_attack(picked)
		overlay.add_marker(Iso.project(picked.spot.x, picked.spot.y), Style.BAD)
		Audio.sfx("ataque", 0.55)
		return
	if picked is Building and (picked as Building).team != 1:
		for candidate in selected_units:
			(candidate as Unit).order_attack(picked)
		overlay.add_marker(Iso.project(picked.pos_u().x, picked.pos_u().y), Style.BAD)
		Audio.sfx("ataque", 0.55)
		return
	if picked is Building and (picked as Building).team == 1 and not (picked as Building).complete and not workers.is_empty():
		for candidate in workers:
			(candidate as Unit).order_build(picked)
		if not others.is_empty():
			_move_group(others, picked.pos_u() + Vector2(0.0, float((picked as Building).size) * 0.5 + 1.5))
		overlay.add_marker(Iso.project(picked.pos_u().x, picked.pos_u().y), Style.GOLD)
		Audio.sfx("orden", 0.5)
		return
	if picked is ResourceNode and not workers.is_empty():
		for candidate in workers:
			(candidate as Unit).order_gather(picked)
		if not others.is_empty():
			_move_group(others, (picked as ResourceNode).spot + Vector2(1.4, 0.8))
		overlay.add_marker(Iso.project((picked as ResourceNode).spot.x, (picked as ResourceNode).spot.y), Style.RING)
		Audio.sfx("orden", 0.5)
		return
	_move_group(selected_units, point)
	overlay.add_marker(Iso.project(point.x, point.y), Style.RING)
	Audio.sfx("orden", 0.5)

func _separate_units(delta: float) -> void:
	var count := units.size()
	for i in count:
		var first = units[i]
		if not is_instance_valid(first):
			continue
		var a := first as Unit
		if not a.alive:
			continue
		for j in range(i + 1, count):
			var second = units[j]
			if not is_instance_valid(second):
				continue
			var b := second as Unit
			if not b.alive:
				continue
			var diff := b.spot - a.spot
			var d := diff.length()
			var min_d := (a.radius + b.radius) * 0.92
			if d < min_d and d > 0.0001:
				var push := diff / d * (min_d - d) * 0.5 * minf(1.0, delta * 10.0)
				a.spot -= push
				b.spot += push
				a.position = Iso.project(a.spot.x, a.spot.y)
				b.position = Iso.project(b.spot.x, b.spot.y)

func _process(delta: float) -> void:
	if running and not paused and not finished:
		elapsed += delta
		_update_camera(delta)
		for candidate in units.duplicate():
			if is_instance_valid(candidate):
				(candidate as Unit).tick(delta)
		for candidate in dying.duplicate():
			if is_instance_valid(candidate):
				(candidate as Unit).tick(delta)
			else:
				dying.erase(candidate)
		_separate_units(delta)
		for candidate in buildings.duplicate():
			if is_instance_valid(candidate):
				(candidate as Building).tick(delta)
		if waves.advance(delta):
			_spawn_wave()
		if placing != "":
			_update_ghost()
	if hud != null:
		hud.refresh(delta)
		if hud.minimap != null:
			hud.minimap.queue_redraw()
