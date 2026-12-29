extends Node

const BATTLE_SCRIPT := "res://screens/battle/battle.gd"

var failures: Array[String] = []

func check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		failures.append(label)
		print("  FAIL ", label)

func player_unit_count(battle: BattleScreen) -> int:
	var total := 0
	for unit in battle.units:
		if is_instance_valid(unit) and unit.team == 1 and unit.alive:
			total += 1
	return total

func step(battle: BattleScreen, seconds: float, dt: float = 0.05) -> void:
	var frames := int(seconds / dt)
	for i in frames:
		battle._process(dt)

func _ready() -> void:
	_test_grid()
	_test_economy()
	_test_combat()
	_test_waves()
	_test_content()
	_test_battle()
	_test_walled_target()
	print("smoke: result")
	if failures.is_empty():
		print("SMOKE OK")
		get_tree().quit(0)
	else:
		print("SMOKE FAILED: ", failures)
		get_tree().quit(1)

func _test_grid() -> void:
	print("unit: battle grid")
	var grid := BattleGrid.new(30)
	check(grid.in_bounds(Vector2i(5, 5)) and not grid.in_bounds(Vector2i(-1, 0)), "bounds")
	var owner := RefCounted.new()
	grid.block(Vector2i(5, 5), owner)
	check(grid.is_solid(Vector2i(5, 5)), "block marks cell solid")
	var path := grid.find_path(Vector2(4.5, 5.5), Vector2(6.5, 5.5))
	check(path.size() >= 3, "path routes around blocked cell")
	var route_clear := true
	for point in path:
		if grid.is_solid(Vector2i(floori(point.x), floori(point.y))):
			route_clear = false
	check(route_clear, "path avoids solid cells")
	check(not grid.can_place(Vector2i(4, 4), 2), "can_place rejects footprint on blocked cell")
	check(grid.can_place(Vector2i(10, 10), 2), "can_place accepts free footprint")
	grid.unblock(Vector2i(5, 5), owner)
	check(not grid.is_solid(Vector2i(5, 5)), "unblock frees cell")
	var spot := grid.free_spot_near(Rect2(10, 10, 2, 2), Vector2(11, 12.5))
	check(not grid.is_solid(Vector2i(floori(spot.x), floori(spot.y))), "free_spot_near returns open cell")

func _test_economy() -> void:
	print("unit: economy")
	var economy := Economy.new()
	economy.set_wallet(1, {"c": 100, "m": 50})
	check(economy.can_afford(1, {"c": 60, "m": 20}), "can_afford true")
	check(not economy.can_afford(1, {"c": 60, "m": 80}), "can_afford false")
	economy.pay(1, {"c": 60})
	check(is_equal_approx(economy.amount(1, "c"), 40.0), "pay subtracts")
	economy.add(1, "m", 25.5)
	check(is_equal_approx(economy.amount(1, "m"), 75.5), "add deposits")
	check(is_equal_approx(economy.total_gathered, 25.5), "total_gathered tracks deposits")
	economy.add(2, "m", 10.0)
	check(is_equal_approx(economy.total_gathered, 25.5), "enemy deposits are not counted")

func _test_combat() -> void:
	print("unit: combat")
	var attacker := Unit.new()
	attacker.def = GameData.unit("granadero")
	var target_unit := Unit.new()
	target_unit.def = GameData.unit("fusilero")
	var expected_unit := maxf(1.0, attacker.def.attack * float(attacker.def.bonus.get("tir", 1.0)) - target_unit.def.armor)
	check(is_equal_approx(Combat.damage(attacker, target_unit), expected_unit), "bonus vs class applied (%.1f)" % expected_unit)
	var building := Building.new()
	building.def = GameData.building("rancho")
	check(is_equal_approx(Combat.damage(attacker, building), maxf(1.0, attacker.def.attack - building.def.armor)), "building armor applied")
	attacker.free()
	target_unit.free()
	building.free()

func _test_waves() -> void:
	print("unit: wave director")
	var director := WaveDirector.new()
	var side := Scenario.Side.new()
	side.wave_interval = 10.0
	side.wave_size = 2
	side.wave_growth = 1
	side.wave_units = ["leal", "amotinado"]
	director.configure(side)
	check(director.active(), "waves active with units")
	check(not director.advance(5.0), "no wave before interval")
	check(director.advance(5.5), "wave due after interval")
	check(director.consume_count() == 2, "first wave size")
	check(director.consume_count() == 3, "second wave grows")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	check(side.wave_units.has(director.next_unit(rng)), "wave unit comes from roster")

func _test_content() -> void:
	print("content: scenarios and definitions")
	var scenario_errors: Array[String] = []
	for index in GameData.missions.size():
		_check_scenario(Scenarios.campaign_mission(index), scenario_errors)
	check(GameData.missions.size() == 15, "15 campaign missions")
	check(scenario_errors.is_empty(), "all campaign scenarios resolve (%s)" % ", ".join(scenario_errors.slice(0, 3)))
	for level in 3:
		var errors: Array[String] = []
		_check_scenario(Scenarios.skirmish(level), errors)
		check(errors.is_empty(), "skirmish level %d resolves" % level)
	for id in GameData.units.keys():
		var def: UnitDef = GameData.units[id]
		if not GameData.fichas.has(def.sprite_key):
			scenario_errors.append("sprite " + def.sprite_key)
	check(scenario_errors.is_empty(), "every unit sprite exists")
	var first := Scenarios.campaign_mission(0)
	check(first.title == "El estrecho" and first.intro_lines.size() > 0, "mission 01 has title and intro lines")
	check(Scenarios.campaign_mission(14).title != "", "15th mission scenario valid")

func _check_scenario(scenario: Scenario, errors: Array[String]) -> void:
	if GameData.clips.is_empty():
		errors.append("clips")
	for side in [scenario.player, scenario.enemy]:
		var typed_side: Scenario.Side = side
		for unit_id in typed_side.units + typed_side.wave_units:
			if not GameData.has_unit(unit_id):
				errors.append(scenario.id + ":unit:" + unit_id)
		for building_id in typed_side.buildings + typed_side.build:
			if not GameData.has_building(building_id):
				errors.append(scenario.id + ":building:" + building_id)
		for building_id in typed_side.trains.keys():
			for unit_id in typed_side.trains[building_id]:
				if not GameData.has_unit(str(unit_id)):
					errors.append(scenario.id + ":train:" + str(unit_id))
	if not GameData.fichas.has(Scenarios.MISSING_SPRITES[0]) and not GameData.fichas.has("vaca"):
		errors.append("sprite data missing")

func _test_battle() -> void:
	print("integration: battle (El estrecho)")
	var battle := Control.new()
	battle.set_script(load(BATTLE_SCRIPT))
	battle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(battle)
	battle.build({"scenario": Scenarios.campaign_mission(0), "auto_start": true})
	battle.set_process(false)
	check(battle.map_size == 76, "map size 76")
	check(player_unit_count(battle) == 6, "6 starting player units")
	check(battle.player_camp != null and battle.enemy_camp != null, "both camps placed")
	check(battle.nodes.size() > 80, "resources scattered (%d)" % battle.nodes.size())
	check(battle.pop_cap(1) >= 10, "pop cap includes camp")
	check(int(battle.economy.amount(1, "c")) == 80 and int(battle.economy.amount(1, "m")) == 180, "starting resources")

	var workers: Array[Unit] = []
	var military: Array[Unit] = []
	for unit in battle.units:
		if unit.team == 1:
			if unit.is_worker:
				workers.append(unit)
			else:
				military.append(unit)
	var wood_before: float = battle.economy.amount(1, "m")
	var tree: ResourceNode = battle.nearest_node("m", workers[0].spot, 40.0)
	check(tree != null, "wood node near base")
	for unit in workers:
		unit.order_gather(tree)
	step(battle, 40.0)
	check(battle.economy.amount(1, "m") >= wood_before + 10.0, "wood gathered and delivered (%.0f -> %.0f)" % [wood_before, battle.economy.amount(1, "m")])

	var food_before: float = battle.economy.amount(1, "c")
	var units_before: int = player_unit_count(battle)
	battle.queue_unit(battle.player_camp, "marinero")
	check(battle.player_camp.queue.size() == 1, "queued marinero")
	check(battle.economy.amount(1, "c") < food_before, "cost paid")
	step(battle, 16.0)
	check(player_unit_count(battle) == units_before + 1, "trained unit spawned")
	check(battle.player_camp.queue.is_empty(), "queue drained")

	var site_cell := Vector2i(int(battle.player_base.x) + 5, int(battle.player_base.y) - 1)
	while not battle._can_place(site_cell, 2) and site_cell.x < battle.map_size - 4:
		site_cell.x += 1
	check(battle._can_place(site_cell, 2), "free 2x2 spot for rancho")
	var cap_before: int = battle.pop_cap(1)
	battle.pay(1, GameData.building("rancho").cost)
	var site: Building = battle._create_building(1, "rancho", site_cell, false)
	check(not site.complete and site.progress == 0.0, "site starts unfinished")
	for unit in workers:
		unit.order_build(site)
	step(battle, 20.0)
	check(site.complete, "builders finished the rancho")
	check(battle.pop_cap(1) == cap_before + 5, "rancho adds 5 pop cap")

	var duel_spot: Vector2 = military[0].spot + Vector2(1.6, 0.0)
	var dummy: Unit = battle._spawn_unit(2, "amotinado", duel_spot)
	for unit in military:
		unit.order_attack(dummy)
	var hp_before: float = dummy.hp
	var kills_before: int = int(battle.stats.kills)
	step(battle, 14.0)
	check(not dummy.alive or dummy.hp < hp_before or int(battle.stats.kills) > kills_before, "military damages an enemy")
	check(not battle.units.has(dummy), "dead units leave the registry")

	battle._spawn_unit(2, "amotinado", battle.player_base + Vector2(2.5, 3.0))
	var found_enemy: Node2D = battle.find_enemy_near(1, battle.player_base, 12.0)
	check(found_enemy != null and found_enemy.team == 2, "find_enemy_near finds an enemy near the base")
	var empty_enemy: Node2D = battle.find_enemy_near(1, Vector2(3.0, 3.0), 1.0)
	check(empty_enemy == null, "find_enemy_near returns null in an empty area")

	var victim: Unit = battle._spawn_unit(2, "amotinado", military[0].spot + Vector2(1.2, 0.0))
	victim.take_damage(999.0)
	check(battle.dying.has(victim) and victim.state == "dead", "dead unit moves to the dying list")
	var first_frame: int = victim.anim.frame_index
	step(battle, 0.35)
	check(is_instance_valid(victim) and victim.anim.frame_index > first_frame, "death animation advances after removal from registry")
	battle.queue_free()

func _test_walled_target() -> void:
	print("unit: walled-off target")
	var battle := Control.new()
	battle.set_script(load(BATTLE_SCRIPT))
	battle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(battle)
	battle.build({"scenario": Scenarios.campaign_mission(0), "auto_start": true})
	battle.set_process(false)
	var probe: Unit = battle._spawn_unit(2, "amotinado", battle.player_base + Vector2(2.5, 3.0))
	check(battle.find_enemy_near(1, battle.player_base, 12.0) == probe, "find_enemy_near returns the closest enemy")
	var cell := Vector2i(30, 40)
	var wall := RefCounted.new()
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dz == 0:
				continue
			battle.grid.block(cell + Vector2i(dx, dz), wall)
	var sealed: Vector2 = Vector2(cell.x + 0.5, cell.y + 0.5)
	var target: Unit = battle._spawn_unit(2, "amotinado", sealed)
	var attacker: Unit = battle._spawn_unit(1, "leal", sealed + Vector2(4.0, 0.0))
	attacker.order_attack(target)
	var entered_solid := false
	step(battle, 6.0)
	if not is_instance_valid(attacker):
		failures.append("attacker unexpectedly freed")
	for i in 30:
		battle._process(0.1)
		if is_instance_valid(attacker) and battle.grid.is_solid(Vector2i(floori(attacker.spot.x), floori(attacker.spot.y))):
			entered_solid = true
	check(is_instance_valid(attacker) and attacker.alive and target.alive, "both units survive behind the wall")
	check(not entered_solid, "attacker never steps into a solid cell")
	check(is_instance_valid(attacker) and attacker.spot.distance_to(sealed) > 1.6, "attacker stays outside the sealed cell")
	battle.queue_free()
