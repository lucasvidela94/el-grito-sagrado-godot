class_name BattleScreen
extends Control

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
var registry: EntityRegistry = EntityRegistry.new()

var units: Array[Unit]:
	get:
		return registry.units
var buildings: Array[Building]:
	get:
		return registry.buildings
var nodes: Array[ResourceNode]:
	get:
		return registry.nodes
var dying: Array[Unit]:
	get:
		return registry.dying
var selection: SelectionController
var placement: PlacementController

var selected_units: Array[Unit]:
	get:
		return selection.selected_units
var selected_building: Building:
	get:
		return selection.selected_building
var player_camp: Building = null
var enemy_camp: Building = null
var player_base := Vector2.ZERO
var enemy_base := Vector2.ZERO
var running := false
var paused := false
var finished := false
var elapsed := 0.0
var countdown := 0.0
var won := false
var exit_spot := Vector2(-1.0, -1.0)
var mission_script: MissionScript = null
var end_text_override := ""
var stats := {"kills": 0, "losses": 0, "built": 0}
var rng := RandomNumberGenerator.new()
var _biome := "pampa"

func build(args: Dictionary) -> void:
	var scenario_arg: Variant = args.get("scenario")
	if scenario_arg is Scenario:
		scenario = scenario_arg
	else:
		scenario = Scenarios.skirmish(0)
	map_size = scenario.map_size
	_biome = scenario.biome
	rng.seed = scenario.seed_value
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
	grid = BattleGrid.new(map_size)
	selection = SelectionController.new(self, self)
	placement = PlacementController.new(self, world)
	hud = Hud.new()
	add_child(hud)
	hud.setup(self, scenario)
	waves.configure(scenario.enemy)
	MapGenerator.new(self, scenario).populate(scenario)
	if scenario.script_id != "":
		mission_script = MissionScripts.create(scenario.script_id)
		if mission_script != null:
			mission_script.setup(self)
			mission_script.build()
	if scenario.mode == "reach":
		_setup_exit_beacon()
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
		selection.select_units(workers)
	for candidate in military:
		(candidate as Unit).order_move(enemy_base + Vector2(0.0, 2.5), true)

func add_beacon(point: Vector2, color: Color = Style.GOLD, sprite_key: String = "cruz") -> Sprite2D:
	var beacon := Sprite2D.new()
	var frame: Dictionary = SheetAnim.still_frame(sprite_key)
	beacon.texture = frame.get("texture")
	beacon.offset = frame.get("offset", Vector2.ZERO)
	beacon.position = Iso.project(point.x, point.y)
	beacon.modulate = color
	entities.add_child(beacon)
	return beacon

func _setup_exit_beacon() -> void:
	var cell: Vector2i = grid.nearest_open(scenario.exit_cell, 10)
	if cell.x < 0:
		cell = scenario.exit_cell
	exit_spot = Vector2(cell.x + 0.5, cell.y + 0.5)
	var beacon := add_beacon(exit_spot, Color(1.0, 0.84, 0.35, 0.95))
	overlay.add_marker(beacon.position, Style.GOLD)

func _begin() -> void:
	hud.close_modal()
	running = true
	countdown = scenario.duration if scenario.mode == "survive" else 0.0
	Audio.play_music(scenario.music)
	Audio.sfx("objetivo", 0.7)
	hud.show_banner(scenario.objective, 3.2)
	if mission_script != null:
		mission_script.start()

func is_solid(cell: Vector2i) -> bool:
	return grid.is_solid(cell)

func find_path(from: Vector2, to: Vector2) -> Array[Vector2]:
	return grid.find_path(from, to)

func can_place(top_left: Vector2i, footprint: int) -> bool:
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

func create_building(team_id: int, type_key: String, top_left: Vector2i, built: bool) -> Building:
	var building := Building.new()
	building.setup(self, type_key, team_id, top_left, built)
	entities.add_child(building)
	_block_footprint(building)
	registry.add_building(building)
	building.died.connect(on_building_died)
	building.attacked.connect(_on_attack_event)
	building.completed.connect(on_building_completed)
	building.train_finished.connect(_on_train_finished)
	return building

func spawn_unit(team_id: int, type_key: String, point: Vector2) -> Unit:
	var unit := Unit.new()
	unit.setup(self, type_key, team_id, point)
	entities.add_child(unit)
	registry.add_unit(unit)
	unit.died.connect(on_unit_died)
	unit.attacked.connect(_on_attack_event)
	return unit

func _on_attack_event(attacker: Node2D, target: Node2D, ranged: bool) -> void:
	on_attack(attacker, target, ranged)

func _on_train_finished(building: Building, unit_type: String) -> void:
	spawn_trained(building, unit_type)

func spawn_node(type_key: String, point: Vector2) -> ResourceNode:
	if not GameData.nodes.has(type_key):
		return null
	var node := ResourceNode.new()
	node.setup(type_key, point)
	entities.add_child(node)
	grid.block(node.cell, node)
	registry.add_node(node)
	node.depleted.connect(release_node)
	return node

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
	return registry.find_enemy_near(team_id, point, radius)

func nearest_drop(team_id: int, kind: String, from: Vector2) -> Building:
	return registry.nearest_drop(team_id, kind, from)

func nearest_node(kind: String, from: Vector2, max_dist: float) -> ResourceNode:
	return registry.nearest_node(kind, from, max_dist)

func release_node(node: ResourceNode) -> void:
	registry.remove_node(node)
	grid.unblock(node.cell, node)
	node.queue_free()

func add_resource(team_id: int, kind: String, amount: float) -> void:
	economy.add(team_id, kind, amount)

func can_afford(team_id: int, cost: Dictionary) -> bool:
	return economy.can_afford(team_id, cost)

func pay(team_id: int, cost: Dictionary) -> void:
	economy.pay(team_id, cost)

func pop_cap(team_id: int) -> int:
	return registry.pop_cap(team_id)

func pop_used(team_id: int) -> int:
	return registry.pop_used(team_id)

func has_pop_room(team_id: int, unit_type: String) -> bool:
	return pop_used(team_id) + GameData.unit(unit_type).pop <= pop_cap(team_id)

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
		Audio.sfx(sound, 0.45, rng.randf_range(0.92, 1.08))
	else:
		Audio.sfx("sable" if rng.randf() < 0.5 else "golpe", 0.4, rng.randf_range(0.9, 1.12))

func on_unit_died(unit: Unit) -> void:
	selection.forget_unit(unit)
	registry.remove_unit(unit)
	if unit.team == 1:
		stats.losses = int(stats.losses) + 1
	else:
		stats.kills = int(stats.kills) + 1
	Audio.sfx("caido", 0.35, rng.randf_range(0.9, 1.1))

func on_building_died(building: Building) -> void:
	_unblock_footprint(building)
	registry.remove_building(building)
	selection.forget_building(building)
	Audio.sfx("derrumbe", 0.6)
	if mission_script != null:
		return
	if building == enemy_camp and scenario.mode == "destroy":
		_finish(true)
	elif building == player_camp:
		_finish(false)

func on_building_completed(building: Building) -> void:
	if building.team == 1:
		stats.built = int(stats.built) + 1
	Audio.sfx("construido", 0.6)

func spawn_trained(building: Building, unit_type: String) -> void:
	var spot := _free_unit_spot(building.footprint_rect())
	var unit := spawn_unit(building.team, unit_type, spot)
	unit.heading = 0.0
	Audio.sfx("listo", 0.45)

func _free_unit_spot(rect: Rect2) -> Vector2:
	var base := Vector2(rect.position.x + rect.size.x * 0.5, rect.end.y + 0.6)
	for i in 8:
		var preferred := base + Vector2(float(i % 4) - 1.5, float(i / 4))
		var spot: Vector2 = grid.free_spot_near(rect, preferred)
		if not unit_occupied(spot):
			return spot
	return grid.free_spot_near(rect, base)

func unit_occupied(point: Vector2) -> bool:
	for unit in registry.units:
		if is_instance_valid(unit) and unit.alive and unit.spot.distance_to(point) < 0.55:
			return true
	return false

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
	placement.start(type_key)

func _spawn_wave() -> void:
	if finished or not waves.active():
		return
	if registry.alive_count(2) > 40:
		return
	var count := waves.consume_count()
	var target_point: Vector2 = player_camp.pos_u() if player_camp != null else player_base
	for i in count:
		var type_key := waves.next_unit(rng)
		var wanted := Vector2i(int(enemy_base.x) - 2 + (i % 6), int(enemy_base.y) + 5 + int(i / 6))
		var cell := grid.nearest_open(wanted, 8)
		var spot := Vector2(wanted.x + 0.5, wanted.y + 0.5)
		if cell.x >= 0:
			spot = Vector2(cell.x + 0.5, cell.y + 0.5)
		var unit := spawn_unit(2, type_key, spot)
		unit.order_move(target_point + Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0)), true)
	Audio.sfx("alarma", 0.65)
	hud.show_banner("¡Ataque enemigo!", 2.6)

func _finish(win: bool) -> void:
	if finished:
		return
	finished = true
	won = win
	running = false
	placement.cancel()
	selection.clear()
	if win and scenario.is_campaign():
		Progress.mark_won(scenario.id)
	Audio.play_music("triunfo" if win else "derrota")
	Audio.sfx("victoria" if win else "derrumbe", 0.8)
	var text := end_text_override if end_text_override != "" else (scenario.victory_text if win else scenario.defeat_text)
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

func finish(win: bool, text: String = "") -> void:
	if finished:
		return
	if text != "":
		end_text_override = text
	_finish(win)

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
	if placement.active():
		placement.cancel()
	elif paused:
		_resume()
	elif not hud.is_modal_open():
		toggle_pause()

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		_on_escape()

func mouse_world() -> Vector2:
	return Iso.unproject(world.get_local_mouse_position())

func screen_to_world(screen_pos: Vector2) -> Vector2:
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
				if placement.active():
					placement.try_place(button.shift_pressed)
				else:
					selection.begin_drag(button.position)
			else:
				selection.end_drag(button.shift_pressed)
			return
		if button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
			if placement.active():
				placement.cancel()
			else:
				selection.issue_order(mouse_world())
			return
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if selection.dragging:
			selection.update_drag(motion.position)
		elif placement.active():
			placement.update_ghost()

func _zoom_camera(factor: float) -> void:
	camera.zoom_by(factor)

func focus_camera(world_px: Vector2) -> void:
	camera.focus(world_px)

func _update_camera(delta: float) -> void:
	camera.pan_from_keys(delta)

func pick_entity(point: Vector2) -> Node2D:
	return registry.pick_entity(point)

func _separate_units(delta: float) -> void:
	var count := units.size()
	for i in count:
		var first: Variant = units[i]
		if not is_instance_valid(first):
			continue
		var a := first as Unit
		if not a.alive:
			continue
		for j in range(i + 1, count):
			var second: Variant = units[j]
			if not is_instance_valid(second):
				continue
			var b := second as Unit
			if not b.alive:
				continue
			var diff := b.spot - a.spot
			var distance := diff.length()
			var min_distance := (a.radius + b.radius) * 0.92
			if distance >= min_distance:
				continue
			var direction: Vector2
			if distance > 0.0001:
				direction = diff / distance
			else:
				var angle := float((a.get_instance_id() + b.get_instance_id()) % 628) * 0.01
				direction = Vector2(cos(angle), sin(angle))
			var push := direction * (min_distance - maxf(distance, 0.0)) * 0.5 * minf(1.0, delta * 10.0)
			var next_a := a.spot - push
			var next_b := b.spot + push
			if not grid.is_solid(Vector2i(floori(next_a.x), floori(next_a.y))):
				a.spot = next_a
				a.position = Iso.project(a.spot.x, a.spot.y)
			if not grid.is_solid(Vector2i(floori(next_b.x), floori(next_b.y))):
				b.spot = next_b
				b.position = Iso.project(b.spot.x, b.spot.y)

func _process(delta: float) -> void:
	if running and not paused and not finished:
		elapsed += delta
		_update_camera(delta)
		if selection.dragging and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			selection.end_drag(Input.is_key_pressed(KEY_SHIFT))
		registry.tick_units(delta)
		registry.tick_dying(delta)
		_separate_units(delta)
		registry.tick_buildings(delta)
		if mission_script != null:
			mission_script.tick(delta)
		else:
			if waves.advance(delta):
				_spawn_wave()
			if scenario.mode == "survive":
				countdown = maxf(0.0, countdown - delta)
				if countdown <= 0.0:
					_finish(true)
			elif scenario.mode == "reach" and exit_spot.x >= 0.0:
				for unit in registry.units:
					if is_instance_valid(unit) and unit.alive and unit.team == 1 and unit.spot.distance_to(exit_spot) <= 1.4:
						_finish(true)
						break
		if placement.active():
			placement.update_ghost()
	if hud != null:
		hud.refresh(0.0 if paused else delta)
		if hud.minimap != null:
			hud.minimap.queue_redraw()
