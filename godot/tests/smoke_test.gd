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

func _new_battle(scenario: Scenario) -> BattleScreen:
	var battle := Control.new()
	battle.set_script(load(BATTLE_SCRIPT))
	battle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(battle)
	battle.build({"scenario": scenario, "auto_start": true})
	battle.set_process(false)
	return battle as BattleScreen

func _wipe_team(battle: BattleScreen, team_id: int) -> void:
	for candidate in battle.registry.units.duplicate():
		if is_instance_valid(candidate) and candidate.team == team_id and candidate.alive:
			candidate.take_damage(100000.0)

func _kill_units(units: Array[Unit]) -> void:
	for candidate in units:
		if is_instance_valid(candidate) and candidate.alive:
			candidate.take_damage(100000.0)

func _teleport(unit: Unit, point: Vector2) -> void:
	unit.spot = point
	unit.position = Iso.project(point.x, point.y)

func _place_building(battle: BattleScreen, type_key: String, center: Vector2) -> Building:
	var def: BuildingDef = GameData.building(type_key)
	var base_cell := Vector2i(floori(center.x), floori(center.y)) - Vector2i(def.size / 2, def.size / 2)
	for radius in 14:
		for dx in range(-radius, radius + 1):
			for dy in range(-radius, radius + 1):
				if absi(dx) != radius and absi(dy) != radius:
					continue
				var cell := base_cell + Vector2i(dx, dy)
				if battle.can_place(cell, def.size):
					return battle.create_building(1, type_key, cell, true)
	return null

func _ready() -> void:
	var saved_won: Dictionary = Progress.won.duplicate()
	Progress.persistence_enabled = false
	_test_content()
	_test_story_narrator()
	_test_battle()
	await _test_walled_target()
	print("smoke: result")
	if failures.is_empty():
		print("SMOKE OK")
	else:
		print("SMOKE FAILED: ", failures)
	Progress.won = saved_won
	Progress.persistence_enabled = true
	if failures.is_empty():
		get_tree().quit(0)
	else:
		get_tree().quit(1)

func tiny_node_check(battle: BattleScreen, cell: Vector2i) -> void:
	var node: ResourceNode = battle.spawn_node("lena", Vector2(cell.x + 0.5, cell.y + 0.5))
	check(node != null and battle.nodes.has(node), "resource node spawned")
	node.take(100000.0)
	check(not battle.nodes.has(node) and not battle.is_solid(cell), "depleted resource node leaves registry and frees its cell")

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
	check(first.title == "El estrecho" and first.intro_lines.size() == 5, "mission 01 has title and 5 intro lines")
	check(Scenarios.campaign_mission(14).title != "", "15th mission scenario valid")
	var with_intro := 0
	var missing_voice: Array[String] = []
	var silent_music: Array[String] = []
	for index in GameData.missions.size():
		var scenario := Scenarios.campaign_mission(index)
		if scenario.intro_lines.is_empty():
			continue
		with_intro += 1
		if scenario.music == "":
			silent_music.append(scenario.id)
		for line in scenario.intro_lines:
			var voice := str(line.get("voice", ""))
			if voice != "" and GameData.clips.has(scenario.id) and not GameData.clips[scenario.id].has(voice):
				missing_voice.append(scenario.id + ":" + voice)
	check(with_intro == 15, "every campaign mission has intro lines (%d)" % with_intro)
	check(missing_voice.is_empty(), "every intro line has a voice clip (%s)" % ", ".join(missing_voice.slice(0, 3)))
	check(silent_music.is_empty(), "every campaign mission has a music track (%s)" % ", ".join(silent_music.slice(0, 3)))
	var last := Scenarios.campaign_mission(14)
	check(last.player.units.has("inmigrante") and last.player.trains.has("campamento"), "m12 roster comes from mission data")
	check(Scenarios.campaign_mission(10).player.trains.has("corral"), "m09 trains jinetes from its corral")
	check(first.mode == "script" and first.script_id == "m01" and first.enemy.buildings.is_empty(), "m01 runs the scripted El estrecho mission without an enemy base")
	check(Scenarios.campaign_mission(1).mode == "script" and Scenarios.campaign_mission(1).script_id == "m02", "m02 runs the scripted Santa María del Buen Aire mission")
	check(",".join(Scenarios.campaign_mission(1).player.trains.get("cuartel", [])) == "rodelero,ballestero,arcabucero,jineteconq", "m02 cuartel trains only its 1536 roster")
	check(Scenarios.campaign_mission(0).player.trains.get("campamento", []).has("marinero"), "m01 camp keeps training its sailors")
	var agua_roster: Array[String] = AguaHirviendoScript.new().enemy_roster()
	check(Scenarios.campaign_mission(2).script_id == "m03" and agua_roster.has("casacaroja"), "m03 is the scripted Reconquista y Defensa with British redcoats")
	check(Scenarios.campaign_mission(5).script_id == "m05" and Scenarios.campaign_mission(5).player.units.has("sanmartin"), "m05 is a scripted San Lorenzo mission with San Martín and Cabral")
	check(Scenarios.campaign_mission(4).script_id == "m04" and Scenarios.campaign_mission(4).player.units.has("belgrano"), "m04 is the scripted Éxodo with Belgrano")
	check(Scenarios.campaign_mission(7).script_id == "m07" and Scenarios.campaign_mission(7).player.units.has("sanmartin"), "m07 is the scripted Andes crossing with San Martín")
	check(Scenarios.campaign_mission(8).script_id == "m08" and Scenarios.campaign_mission(8).player.units.has("mansilla"), "m08 is the scripted Vuelta de Obligado with Mansilla")
	check(Scenarios.campaign_mission(12).script_id == "m10" and Scenarios.campaign_mission(12).player.units.has("carmen"), "m10 is the scripted frontera with Mamá Carmen")
	check(Scenarios.campaign_mission(13).script_id == "m11" and Scenarios.campaign_mission(13).player.units.has("moreno"), "m11 is the scripted fuga del Perito with Moreno")
	check(Scenarios.campaign_mission(14).script_id == "m12" and Scenarios.campaign_mission(14).player.units.has("inmigrante"), "m12 is the scripted granero del mundo")
	var curu_roster: Array[String] = CurupaytiScript.new().enemy_roster()
	check(Scenarios.campaign_mission(11).script_id == "curupayti" and curu_roster.has("paraguayo"), "curupayti is the scripted trench assault with Paraguayan infantry")
	var obrigado_roster: Array[String] = ObligadoScript.new().enemy_roster()
	check(obrigado_roster.has("infante_marina"), "m08 enemy is the Anglo-French marine landing")
	var front_roster: Array[String] = LaFronteraScript.new().enemy_roster()
	check(front_roster.has("weichafe") and front_roster.has("boleadorc"), "m10 enemy fields Salinas Grandes lancers and boleros")
	var granero_roster: Array[String] = GraneroMundoScript.new().enemy_roster()
	check(granero_roster.size() == 2 and granero_roster[0] == "gaucho", "m12 enemy fields only gauchos")
	var m09 := Scenarios.campaign_mission(10)
	check(m09.enemy.display_name == "El desierto" and m09.enemy.units.is_empty() and m09.enemy.wave_units.is_empty() and m09.enemy.buildings.is_empty(), "m09 has no enemy army or base")
	var mode_counts := {"destroy": 0, "survive": 0, "reach": 0}
	var guard_errors: Array[String] = []
	var expected_enemies := {
		"m01": ["amotinado"], "m02": ["lancero", "arquero", "boleador", "incendiario"],
		"m03": ["casacaroja", "highlander", "dragon"], "mayo": ["realista", "realistab", "realistac"],
		"m04": ["realista", "realistab", "realistac"], "m05": ["realista", "realistab", "realistac"],
		"m06": ["realista", "realistab", "realistac"], "m07": ["realista", "realistab", "realistac"],
		"m08": ["infante_marina"], "caseros": ["federal", "federalc"], "m09": [],
		"curupayti": ["paraguayo", "paraguayoc"],
		"m10": ["weichafe", "boleadorc"], "m11": ["lancero", "weichafe", "boleadorc"], "m12": ["gaucho"],
	}
	for index in GameData.missions.size():
		var sc := Scenarios.campaign_mission(index)
		mode_counts[sc.mode] = int(mode_counts.get(sc.mode, 0)) + 1
		var narrative: Dictionary = GameData.missions_narrative.get(sc.id, {})
		var team2_names: Array[String] = []
		for player in narrative.get("players", []):
			if int(player.get("team", 1)) == 2:
				team2_names.append(str(player.get("name", "")))
		if team2_names.is_empty():
			if not sc.enemy.units.is_empty() or not sc.enemy.wave_units.is_empty() or not sc.enemy.buildings.is_empty():
				guard_errors.append(sc.id + ":enemy-without-team2")
		else:
			if not team2_names.has(sc.enemy.display_name):
				guard_errors.append(sc.id + ":name:" + sc.enemy.display_name)
			if sc.enemy.units.is_empty() and sc.enemy.wave_units.is_empty() and sc.script_id == "":
				guard_errors.append(sc.id + ":no-enemy-troops")
		if sc.mode == "destroy" and not sc.enemy.buildings.has("campamento"):
			guard_errors.append(sc.id + ":no-enemy-camp")
		if sc.mode != "destroy" and not sc.enemy.buildings.is_empty():
			guard_errors.append(sc.id + ":enemy-base-in-non-destroy")
		if sc.script_id != "":
			var mission_script: MissionScript = MissionScripts.create(sc.script_id)
			if mission_script == null:
				guard_errors.append(sc.id + ":script-missing")
			else:
				var roster: Array[String] = mission_script.enemy_roster()
				if not expected_enemies.has(sc.id):
					guard_errors.append(sc.id + ":no-expected-enemies")
				var allowed: Array = expected_enemies.get(sc.id, [])
				if team2_names.is_empty():
					if not roster.is_empty():
						guard_errors.append(sc.id + ":script-enemy-without-team2")
				else:
					if roster.is_empty():
						guard_errors.append(sc.id + ":empty-script-roster")
					for unit_id in roster:
						if not GameData.has_unit(unit_id):
							guard_errors.append(sc.id + ":script-unit:" + unit_id)
						if not allowed.has(unit_id):
							guard_errors.append(sc.id + ":enemy-side:" + unit_id)
				for building_id in mission_script.required_buildings():
					if not sc.player.build.has(building_id):
						guard_errors.append(sc.id + ":missing-build:" + building_id)
	check(mode_counts["destroy"] == 0 and mode_counts["survive"] == 0 and mode_counts["reach"] == 0 and mode_counts["script"] == 15, "all 15 campaign missions run a MissionScript (%s)" % str(mode_counts))
	check(guard_errors.is_empty(), "enemy sides match original team-2 players and mission mode (%s)" % ", ".join(guard_errors.slice(0, 3)))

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
	if not GameData.fichas.has("vaca"):
		errors.append("sprite data missing")

func _test_battle() -> void:
	print("integration: battle (El estrecho)")
	var battle := Control.new()
	battle.set_script(load(BATTLE_SCRIPT))
	battle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(battle)
	battle.build({"scenario": Scenarios.campaign_mission(0), "auto_start": true})
	battle.set_process(false)
	battle.countdown = 9999.0
	check(battle.map_size == 76, "map size 76")
	check(player_unit_count(battle) == 6, "6 starting player units")
	check(battle.player_camp != null and battle.enemy_camp == null, "player camp placed and survival mission has no enemy base")
	check(battle.nodes.size() > 80, "resources scattered (%d)" % battle.nodes.size())
	check(battle.pop_cap(1) >= 10, "pop cap includes camp")
	check(int(battle.economy.amount(1, "c")) == 80 and int(battle.economy.amount(1, "m")) == 140, "starting resources")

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

	battle.selection.select_units(workers)
	check(battle.selected_units.size() == workers.size(), "selection controller selects units")
	battle.placement.start("rancho")
	check(battle.placement.active() and battle.placement.ghost.visible, "placement controller shows ghost")
	battle.placement.cancel()
	check(not battle.placement.active() and not battle.placement.ghost.visible, "placement controller cancels")
	battle.selection.clear()
	check(battle.selected_units.is_empty(), "selection controller clears")

	var spare_cell := Vector2i(int(battle.player_base.x) - 8, int(battle.player_base.y))
	tiny_node_check(battle, spare_cell)

	var food_before: float = battle.economy.amount(1, "c")
	var units_before: int = player_unit_count(battle)
	battle.queue_unit(battle.player_camp, "marinero")
	check(battle.player_camp.queue.size() == 1, "queued marinero")
	check(battle.economy.amount(1, "c") < food_before, "cost paid")
	step(battle, 16.0)
	check(player_unit_count(battle) == units_before + 1, "trained unit spawned")
	check(battle.player_camp.queue.is_empty(), "queue drained")

	var existing: Array = battle.units.duplicate()
	battle.economy.add(1, "c", 200.0)
	var pop_before: int = battle.pop_cap(1)
	battle.queue_unit(battle.player_camp, "marinero")
	step(battle, 2.0)
	battle.queue_unit(battle.player_camp, "marinero")
	step(battle, 26.0)
	var fresh: Array[Unit] = []
	for unit in battle.units:
		if not existing.has(unit):
			fresh.append(unit)
	check(fresh.size() == 2 and pop_before >= 10, "two more units trained")
	check(fresh.size() == 2 and fresh[0].spot.distance_to(fresh[1].spot) > 0.4, "trained units do not stack on spawn")

	var site_cell := Vector2i(int(battle.player_base.x) + 5, int(battle.player_base.y) - 1)
	while not battle.can_place(site_cell, 2) and site_cell.x < battle.map_size - 4:
		site_cell.x += 1
	check(battle.can_place(site_cell, 2), "free 2x2 spot for rancho")
	var cap_before: int = battle.pop_cap(1)
	battle.pay(1, GameData.building("rancho").cost)
	var site: Building = battle.create_building(1, "rancho", site_cell, false)
	check(not site.complete and site.progress == 0.0, "site starts unfinished")
	for unit in workers:
		unit.order_build(site)
	step(battle, 20.0)
	check(site.complete, "builders finished the rancho")
	check(battle.pop_cap(1) == cap_before + 5, "rancho adds 5 pop cap")

	var duel_spot: Vector2 = military[0].spot + Vector2(1.6, 0.0)
	var dummy: Unit = battle.spawn_unit(2, "amotinado", duel_spot)
	var signal_hits := [0]
	military[0].attacked.connect(func(_attacker: Unit, _target: Node2D, _ranged: bool) -> void: signal_hits[0] += 1)
	for unit in military:
		unit.order_attack(dummy)
	var hp_before: float = dummy.hp
	var kills_before: int = int(battle.stats.kills)
	step(battle, 14.0)
	check(not dummy.alive or dummy.hp < hp_before or int(battle.stats.kills) > kills_before, "military damages an enemy")
	check(signal_hits[0] > 0, "attacked signal fires with attacker, target and range")
	check(not battle.units.has(dummy), "dead units leave the registry")

	battle.spawn_unit(2, "amotinado", battle.player_base + Vector2(2.5, 3.0))
	var found_enemy: Node2D = battle.find_enemy_near(1, battle.player_base, 12.0)
	check(found_enemy != null and found_enemy.team == 2, "find_enemy_near finds an enemy near the base")
	var empty_enemy: Node2D = battle.find_enemy_near(1, Vector2(3.0, 3.0), 1.0)
	check(empty_enemy == null, "find_enemy_near returns null in an empty area")

	var victim: Unit = battle.spawn_unit(2, "amotinado", military[0].spot + Vector2(1.2, 0.0))
	victim.take_damage(999.0)
	check(battle.dying.has(victim) and victim.state == Unit.State.DEAD, "dead unit moves to the dying list")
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
	var destroy_scenario := Scenarios.skirmish(0)
	destroy_scenario.id = "test_destroy"
	destroy_scenario.index = 0
	destroy_scenario.mode = "destroy"
	destroy_scenario.script_id = ""
	battle.build({"scenario": destroy_scenario, "auto_start": true})
	battle.set_process(false)
	var probe: Unit = battle.spawn_unit(2, "amotinado", battle.player_base + Vector2(2.5, 3.0))
	var probe_far: Unit = battle.spawn_unit(2, "amotinado", battle.player_base + Vector2(5.5, 4.5))
	check(battle.find_enemy_near(1, battle.player_base, 12.0) == probe, "find_enemy_near returns the closest enemy")
	battle.registry.units.erase(probe)
	battle.registry.units.erase(probe_far)
	battle.dying.erase(probe)
	battle.dying.erase(probe_far)
	probe.queue_free()
	probe_far.queue_free()
	var cell := Vector2i(30, 40)
	var wall := RefCounted.new()
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dz == 0:
				continue
			battle.grid.block(cell + Vector2i(dx, dz), wall)
	var sealed: Vector2 = Vector2(cell.x + 0.5, cell.y + 0.5)
	var target: Unit = battle.spawn_unit(2, "amotinado", sealed)
	var attacker: Unit = battle.spawn_unit(1, "leal", sealed + Vector2(4.0, 0.0))
	attacker.order_attack(target)
	var entered_solid := false
	var moved_into_solid := false
	var mover: Unit = battle.spawn_unit(1, "leal", sealed + Vector2(0.0, 4.0))
	mover.order_move(sealed)
	for i in 60:
		battle._process(0.1)
		if is_instance_valid(attacker) and battle.grid.is_solid(Vector2i(floori(attacker.spot.x), floori(attacker.spot.y))):
			entered_solid = true
		if is_instance_valid(mover) and battle.grid.is_solid(Vector2i(floori(mover.spot.x), floori(mover.spot.y))):
			moved_into_solid = true
	check(is_instance_valid(attacker) and attacker.alive and target.alive, "both units survive behind the wall")
	check(not entered_solid, "attacker never steps into a solid cell")
	check(is_instance_valid(attacker) and attacker.spot.distance_to(sealed) > 1.6, "attacker stays outside the sealed cell")
	check(not moved_into_solid, "unreachable move order never crosses walls")
	check(is_instance_valid(mover) and mover.order != Unit.Order.MOVE and mover.state != Unit.State.MOVE, "unreachable move order gives up instead of stalling")

	var marcher: Unit = battle.spawn_unit(1, "leal", sealed + Vector2(-18.0, -20.0))
	var march_target := sealed + Vector2(-30.0, -20.0)
	marcher.order_move(march_target, true)
	var victim2: Unit = battle.spawn_unit(2, "amotinado", marcher.spot + Vector2(1.2, 0.0))
	victim2.take_damage(60.0)
	step(battle, 4.0)
	check(not is_instance_valid(victim2) or not victim2.alive, "auto-acquired enemy is killed")
	check(marcher.order == Unit.Order.ATTACK_MOVE and marcher.state == Unit.State.MOVE, "attack-move resumes after auto combat")

	battle.enemy_camp.take_damage(100000.0)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "destroying the enemy camp ends the battle")
	check(battle.hud.is_modal_open(), "victory modal is shown")
	check(Progress.is_won("test_destroy"), "winning a campaign mission marks it as won")
	battle.queue_free()
	await get_tree().process_frame
	_test_defeat()

func _test_defeat() -> void:
	print("integration: defeat condition")
	var battle := Control.new()
	battle.set_script(load(BATTLE_SCRIPT))
	battle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(battle)
	battle.build({"scenario": Scenarios.skirmish(0), "auto_start": true})
	battle.set_process(false)
	battle.player_camp.take_damage(100000.0)
	check(battle.finished and not battle.won and battle.hud.is_modal_open(), "losing the player camp ends the battle")
	check(battle.hud.is_modal_open(), "defeat modal is shown")
	battle.queue_free()
	_test_survival()
	_test_san_lorenzo()
	_test_el_estrecho()
	_test_santa_maria()
	_test_tierra_arrasada()
	_test_el_cruce()
	_test_obligado()
	_test_la_frontera()
	_test_la_fuga()
	_test_granero_mundo()
	_test_agua_hirviendo()
	_test_mayo()
	_test_guerra_gaucha()
	_test_pan_y_carne()
	_test_curupayti()
	_test_caseros()
	_test_real_routes()

func _test_survival() -> void:
	print("integration: survival objective")
	var scenario := Scenarios.skirmish(0)
	scenario.mode = "survive"
	scenario.duration = 1.5
	var battle := Control.new()
	battle.set_script(load(BATTLE_SCRIPT))
	battle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(battle)
	battle.build({"scenario": scenario, "auto_start": true})
	battle.set_process(false)
	step(battle, 0.4)
	check(not battle.finished and battle.countdown > 0.0, "countdown runs during a survival mission (%.2f)" % battle.countdown)
	if battle.enemy_camp != null:
		battle.enemy_camp.take_damage(100000.0)
		check(not battle.finished, "destroying the enemy camp does not end a survival mission")
	step(battle, 1.3)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "survival mission ends with victory when time runs out")
	_test_reach()
	battle.queue_free()

func _test_reach() -> void:
	print("integration: reach objective")
	var scenario := Scenarios.skirmish(0)
	scenario.mode = "reach"
	scenario.exit_cell = Vector2i(66, 10)
	scenario.enemy.wave_units.clear()
	var battle := Control.new()
	battle.set_script(load(BATTLE_SCRIPT))
	battle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(battle)
	battle.build({"scenario": scenario, "auto_start": true})
	battle.set_process(false)
	var runner: Unit = battle.spawn_unit(1, "aldeano", battle.exit_spot)
	check(battle.scenario.mode == "reach" and battle.exit_spot.x >= 0.0, "reach mission has an exit mark")
	battle._process(0.05)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "reaching the exit mark wins the mission")
	runner.queue_free()
	battle.queue_free()

func _test_san_lorenzo() -> void:
	print("integration: San Lorenzo mission script")
	var battle := _new_battle(Scenarios.campaign_mission(5))
	check(battle.mission_script is SanLorenzoScript, "m05 loads SanLorenzoScript")
	check(player_unit_count(battle) == 8 and battle.player_camp == null, "m05 starts with 8 granaderos and no base")
	var guard := battle.mission_script as SanLorenzoScript
	check(guard.enemies.size() == 6, "m05 spawns a six-man royalist column")
	check(guard.current_step() != null and guard.current_step().id == &"wait", "m05 starts waiting for the landing")
	battle._process(0.2)
	check(guard.current_step() != null and guard.current_step().id == &"wait", "the column is still far after 0.2s")
	var waited := 0.2
	while guard.current_step() != null and guard.current_step().id == &"wait" and waited < 8.0:
		battle._process(0.1)
		waited += 0.1
	check(guard.current_step() != null and guard.current_step().id == &"charge" and waited > 1.5, "the charge step starts when the column closes in (%.1fs)" % waited)
	var rider: Unit = guard.alive_units(1)[0]
	rider.order_attack(guard.enemies[0])
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"fight", "ordering the attack starts the fight")
	step(battle, 2.6, 0.05)
	check(guard.fall_triggered and guard.current_step() != null and guard.current_step().id == &"rescue", "after 2.5s of fight San Martín falls and the rescue starts")
	check(guard.san_martin.stunned, "the fallen San Martín is stunned")
	guard.cabral.spot = guard.san_martin.spot + Vector2(7.0, 0.0)
	guard.cabral.position = Iso.project(guard.cabral.spot.x, guard.cabral.spot.y)
	for enemy in guard.enemies:
		if is_instance_valid(enemy) and enemy.alive:
			enemy.take_damage(100000.0)
	battle._process(0.05)
	check(not battle.finished and guard.current_step() != null and guard.current_step().id == &"rescue", "breaking the column during the rescue does not skip it")
	battle._process(0.05)
	check(not battle.finished and guard.san_martin.stunned and guard.current_step() != null and guard.current_step().id == &"rescue", "the rescue is still pending while Cabral is away")
	guard.cabral.spot = guard.san_martin.spot + Vector2(0.5, 0.0)
	guard.cabral.position = Iso.project(guard.cabral.spot.x, guard.cabral.spot.y)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"pursue", "Cabral reaches San Martín and the mission moves to the pursuit")
	check(not guard.san_martin.stunned and is_equal_approx(guard.san_martin.hp, guard.san_martin.max_hp), "San Martín is back on his feet with full health")
	check(not guard.cabral.alive, "Cabral dies saving San Martín")
	battle._process(0.05)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "m05 ends with victory when the column is broken")
	check(battle.end_text_override.contains("a costa de su vida"), "m05 keeps the original ending after the scripted text")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(5))
	_wipe_team(lost, 1)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "m05 is lost when the granaderos are wiped out")
	lost.queue_free()

	var early := _new_battle(Scenarios.campaign_mission(5))
	var early_guard := early.mission_script as SanLorenzoScript
	early_guard.alive_units(1)[0].order_attack(early_guard.enemies[0])
	early._process(0.05)
	check(early_guard.current_step() != null and early_guard.current_step().id == &"charge", "attacking during the wait advances to the charge instead of soft-locking")
	early._process(0.05)
	check(early_guard.current_step() != null and early_guard.current_step().id == &"fight", "an explicit attack order starts the fight")
	early.queue_free()

	var convent_lost := _new_battle(Scenarios.campaign_mission(5))
	var convent_guard := convent_lost.mission_script as SanLorenzoScript
	for unit in convent_guard.alive_units(1):
		_teleport(unit, convent_lost.player_base + Vector2(-12.0, -10.0))
	for enemy in convent_guard.enemies:
		if is_instance_valid(enemy):
			_teleport(enemy, convent_guard.convent + Vector2(0.2, 0.0))
			enemy.stunned = true
	step(convent_lost, 1.0, 0.5)
	check(not convent_lost.finished, "the convent needs three seconds of uncontested enemy presence")
	step(convent_lost, 2.6, 0.5)
	check(convent_lost.finished and not convent_lost.won and convent_lost.hud.is_modal_open(), "losing the convent to the royalists loses m05")
	convent_lost.queue_free()

	var rescue_lost := _new_battle(Scenarios.campaign_mission(5))
	var rescue_guard := rescue_lost.mission_script as SanLorenzoScript
	rescue_guard.alive_units(1)[0].order_attack(rescue_guard.enemies[0])
	rescue_lost._process(0.05)
	rescue_lost._process(0.05)
	step(rescue_lost, 2.6, 0.05)
	check(rescue_guard.current_step() != null and rescue_guard.current_step().id == &"rescue", "m05 reaches the rescue before the timeout check")
	_teleport(rescue_guard.cabral, rescue_lost.player_base + Vector2(-12.0, -10.0))
	for enemy in rescue_guard.enemies:
		if is_instance_valid(enemy) and enemy.alive:
			enemy.take_damage(100000.0)
	step(rescue_lost, 30.4, 0.5)
	check(rescue_lost.finished and not rescue_lost.won and rescue_lost.hud.is_modal_open(), "m05 is lost when the rescue times out")
	rescue_lost.queue_free()

	var cabral_lost := _new_battle(Scenarios.campaign_mission(5))
	var cabral_guard := cabral_lost.mission_script as SanLorenzoScript
	cabral_guard.alive_units(1)[0].order_attack(cabral_guard.enemies[0])
	cabral_lost._process(0.05)
	cabral_lost._process(0.05)
	step(cabral_lost, 2.6, 0.05)
	cabral_guard.cabral.take_damage(100000.0)
	cabral_lost._process(0.05)
	check(cabral_lost.finished and not cabral_lost.won and cabral_lost.hud.is_modal_open(), "m05 is lost when Cabral falls during the rescue")
	cabral_lost.queue_free()

func _test_el_estrecho() -> void:
	print("integration: El estrecho mission script")
	var battle := _new_battle(Scenarios.campaign_mission(0))
	check(battle.mission_script is ElEstrechoScript, "m01 loads ElEstrechoScript")
	var guard := battle.mission_script as ElEstrechoScript
	check(guard.current_step() != null and guard.current_step().id == &"cross", "m01 starts asking for a cross")
	var cross_cell: Vector2i = battle.grid.nearest_open(Vector2i(int(battle.player_base.x) - 4, int(battle.player_base.y) + 2))
	battle.pay(1, GameData.building("cruz").cost)
	var site: Building = battle.create_building(1, "cruz", cross_cell, false)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"cross", "an unfinished cross site does not advance the step")
	for candidate in battle.registry.units:
		if is_instance_valid(candidate) and candidate.team == 1 and candidate.alive and candidate.is_worker:
			candidate.order_build(site)
	var built_wait := 0.0
	while not site.complete and built_wait < 12.0:
		battle._process(0.1)
		built_wait += 0.1
	check(site.complete, "m01 workers finish the cross with normal build orders")
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"mutiny" and guard.waves.size() == 4, "finishing the cross triggers the mutiny with four amotinados")
	for enemy in guard.waves:
		if is_instance_valid(enemy) and enemy.alive:
			enemy.take_damage(100000.0)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"winter" and guard.waves.size() == 3, "clearing the mutiny starts the winter wave")
	for enemy in guard.waves:
		if is_instance_valid(enemy) and enemy.alive:
			enemy.take_damage(100000.0)
	step(battle, 31.0, 0.1)
	check(guard.current_step() != null and guard.current_step().id == &"strait", "surviving the winter advances to the strait")
	var scout: Unit = null
	for unit in battle.registry.units:
		if is_instance_valid(unit) and unit.team == 1 and unit.alive:
			scout = unit
			break
	scout.spot = guard.strait_point + Vector2(0.4, 0.0)
	scout.position = Iso.project(scout.spot.x, scout.spot.y)
	battle._process(0.05)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "reaching the strait wins the mission")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(0))
	lost.player_camp.take_damage(100000.0)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "m01 is lost when the camp falls")
	lost.queue_free()

func _test_santa_maria() -> void:
	print("integration: Santa María del Buen Aire mission script")
	var battle := _new_battle(Scenarios.campaign_mission(1))
	check(battle.mission_script is SantaMariaScript, "m02 loads SantaMariaScript")
	var guard := battle.mission_script as SantaMariaScript
	check(guard.current_step() != null and guard.current_step().id == &"hunger", "m02 starts with the hunger objective")
	check(int(round(battle.economy.amount(1, "c"))) == 60, "m02 starts with its scripted rations")
	battle.economy.add(1, "c", 65.0)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"raid" and guard.waves.size() == 3, "gathering food triggers the first Querandí raid")
	for enemy in guard.waves:
		if is_instance_valid(enemy) and enemy.alive:
			enemy.take_damage(100000.0)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"siege" and guard.waves.size() == 4, "clearing the raid triggers the fire-arrow siege")
	for enemy in guard.waves:
		if is_instance_valid(enemy) and enemy.alive:
			enemy.take_damage(100000.0)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"stand" and guard.waves.size() == 2, "clearing the siege starts the last attack")
	for enemy in guard.waves:
		if is_instance_valid(enemy) and enemy.alive:
			enemy.take_damage(100000.0)
	step(battle, 21.0, 0.1)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "holding the fort wins the mission")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(1))
	_wipe_team(lost, 1)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "m02 is lost when the defenders are wiped out")
	lost.queue_free()

func _test_tierra_arrasada() -> void:
	print("integration: Tierra arrasada mission script")
	var battle := _new_battle(Scenarios.campaign_mission(4))
	check(battle.mission_script is TierraArrasadaScript, "m04 loads TierraArrasadaScript")
	var guard := battle.mission_script as TierraArrasadaScript
	check(guard.current_step() != null and guard.current_step().id == &"leave", "m04 starts with the caravan loads step")
	_teleport(guard.belgrano, guard.rally_point + Vector2(0.4, 0.0))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"leave", "m04 needs food before leaving")
	battle.economy.add(1, "c", 80.0)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"vado" and guard.waves.size() == 5, "loading the caravan triggers the royalist vanguard")
	_kill_units(guard.waves)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"tucuman", "breaking the vanguard opens the road to Tucumán")
	battle.player_camp.take_damage(100000.0)
	battle._process(0.05)
	check(not battle.finished, "m04 does not lose after leaving Jujuy if the abandoned camp falls")
	var escorts: Array[Unit] = []
	for candidate in battle.registry.units:
		if is_instance_valid(candidate) and candidate.alive and candidate.team == 1 and candidate != guard.belgrano and escorts.size() < 2:
			escorts.append(candidate)
	_teleport(guard.belgrano, guard.tucuman_point + Vector2(0.3, 0.0))
	battle._process(0.05)
	check(not battle.finished, "m04 needs an escort to reach Tucumán with Belgrano")
	for i in escorts.size():
		_teleport(escorts[i], guard.tucuman_point + Vector2(0.6 * float(i + 1), 0.5))
	battle._process(0.05)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "reaching Tucumán with Belgrano and his escort wins m04")
	check(battle.end_text_override.contains("Tucumán salva la Revolución"), "m04 keeps the original ending after the scripted text")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(4))
	var lost_guard := lost.mission_script as TierraArrasadaScript
	lost_guard.belgrano.take_damage(100000.0)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "m04 is lost when Belgrano falls")
	lost.queue_free()

func _test_el_cruce() -> void:
	print("integration: El cruce mission script")
	var battle := _new_battle(Scenarios.campaign_mission(7))
	check(battle.mission_script is ElCruceScript, "m07 loads ElCruceScript")
	var guard := battle.mission_script as ElCruceScript
	check(guard.current_step() != null and guard.current_step().id == &"prepare", "m07 starts with the crossing preparations")
	var mastil := _place_building(battle, "mastil", battle.player_base + Vector2(-5.0, 4.0))
	check(mastil != null, "m07 test places the flag mast")
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"prepare", "m07 needs three mules before crossing")
	battle.spawn_unit(1, "mula", battle.player_base + Vector2(1.0, 5.0))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"cross", "the mast and three mules start the crossing")
	_teleport(guard.san_martin, guard.pass_point + Vector2(0.2, 0.0))
	var escorts: Array[String] = ["ohiggins", "soler", "lasheras"]
	for i in escorts.size():
		_teleport(guard.actor(escorts[i]), guard.pass_point + Vector2(0.8 * float(i + 1), 0.4))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"chacabuco" and guard.enemies.size() == 6, "the column reaching Chile triggers Chacabuco")
	check(guard.enemies[0].spot.distance_to(battle.player_base) > guard.pass_point.distance_to(battle.player_base), "m07 royalists spawn beyond the pass, away from the camp")
	_kill_units(guard.enemies)
	battle._process(0.05)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "breaking the royalist line wins m07")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(7))
	var lost_guard := lost.mission_script as ElCruceScript
	lost_guard.san_martin.take_damage(100000.0)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "m07 is lost when San Martín falls")
	lost.queue_free()

	var lost_o := _new_battle(Scenarios.campaign_mission(7))
	var lost_o_guard := lost_o.mission_script as ElCruceScript
	lost_o_guard.ohiggins.take_damage(100000.0)
	lost_o._process(0.05)
	check(lost_o.finished and not lost_o.won and lost_o.hud.is_modal_open(), "m07 is lost when O'Higgins falls")
	lost_o.queue_free()

func _test_obligado() -> void:
	print("integration: Vuelta de Obligado mission script")
	var battle := _new_battle(Scenarios.campaign_mission(8))
	check(battle.mission_script is ObligadoScript, "m08 loads ObligadoScript")
	var guard := battle.mission_script as ObligadoScript
	check(guard.current_step() != null and guard.current_step().id == &"batteries", "m08 starts asking for batteries")
	_place_building(battle, "bateria", battle.player_base + Vector2(-10.0, -8.0))
	for i in 2:
		_place_building(battle, "bateria", battle.player_base + Vector2(5.0, -5.0 + float(i) * 3.0))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"batteries", "m08 ignores batteries away from the river line")
	_place_building(battle, "bateria", battle.player_base + Vector2(5.0, 1.0))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"barrage" and guard.waves.size() == 4, "three river batteries start the barrage with the first landing")
	_kill_units(guard.waves)
	step(battle, 12.6, 0.1)
	check(guard.second_wave_spawned and guard.waves.size() == 9, "the second landing arrives after twelve seconds")
	_kill_units(guard.waves)
	step(battle, 16.0, 0.1)
	check(guard.current_step() != null and guard.current_step().id == &"beach" and guard.waves.size() == 6, "holding the barrage advances to the final beach landing")
	_kill_units(guard.waves)
	battle._process(0.05)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "clearing the beach wins m08")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(8))
	var lost_guard := lost.mission_script as ObligadoScript
	lost_guard.waves.clear()
	lost.player_camp.take_damage(100000.0)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "m08 is lost when the camp falls")
	lost.queue_free()

func _test_la_frontera() -> void:
	print("integration: La frontera mission script")
	var battle := _new_battle(Scenarios.campaign_mission(12))
	check(battle.mission_script is LaFronteraScript, "m10 loads LaFronteraScript")
	var guard := battle.mission_script as LaFronteraScript
	check(guard.current_step() != null and guard.current_step().id == &"malon" and guard.waves.size() == 5 and not guard.malon_launched, "m10 starts with the malón waiting outside sight")
	check(guard.waves[0].spot.distance_to(battle.player_base) > 10.0, "m10 malón spawns outside the riders' sight")
	_kill_units(guard.waves)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"zanja", "beating the malón advances to the trench")
	for i in 3:
		_place_building(battle, "zanja", battle.player_base + Vector2(-7.0, -3.0 + float(i) * 3.0))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"river" and guard.roca != null and guard.waves.size() == 5, "three trench sections bring Roca and the ambush")
	_teleport(guard.roca, guard.river_point + Vector2(0.4, 0.0))
	_kill_units(guard.waves)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"flag", "reaching the river and clearing the ambush advances to the flag")
	var mastil := _place_building(battle, "mastil", guard.river_point + Vector2(1.0, 0.5))
	check(mastil != null, "m10 test plants the mast at the river")
	battle._process(0.05)
	check(not battle.finished and guard.current_step() != null and guard.current_step().id == &"flag", "m10 takes a moment to plant the flag at the river")
	step(battle, 2.2, 0.1)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "planting the mast at the river wins m10")
	battle.queue_free()

	var camp_lost := _new_battle(Scenarios.campaign_mission(12))
	camp_lost.player_camp.take_damage(100000.0)
	camp_lost._process(0.05)
	check(camp_lost.finished and not camp_lost.won and camp_lost.hud.is_modal_open(), "m10 is lost when the fortín falls to the malón")
	camp_lost.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(12))
	var lost_guard := lost.mission_script as LaFronteraScript
	_kill_units(lost_guard.waves)
	lost._process(0.05)
	for i in 3:
		_place_building(lost, "zanja", lost.player_base + Vector2(-7.0, -3.0 + float(i) * 3.0))
	lost._process(0.05)
	lost_guard.roca.take_damage(100000.0)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "m10 is lost when Roca falls on the march")
	lost.queue_free()

func _test_la_fuga() -> void:
	print("integration: La fuga del Perito mission script")
	var battle := _new_battle(Scenarios.campaign_mission(13))
	check(battle.mission_script is LaFugaScript, "m11 loads LaFugaScript")
	check(battle.player_camp == null, "m11 starts without a camp")
	var guard := battle.mission_script as LaFugaScript
	check(guard.current_step() != null and guard.current_step().id == &"supplies", "m11 starts preparing the escape")
	var min_supply := 1e9
	for point in guard.supply_points:
		min_supply = minf(min_supply, point.distance_to(battle.player_base))
	check(min_supply >= 5.0, "m11 supply markers stay clear of the spawn area (%.1f)" % min_supply)
	var collected := 0
	for point in guard.supply_points:
		_teleport(guard.moreno, point + Vector2(0.3, 0.0))
		battle._process(0.05)
		collected += 1
		if collected < 3:
			check(guard.current_step() != null and guard.current_step().id == &"supplies", "m11 still needs supplies (%d)" % collected)
	check(guard.current_step() != null and guard.current_step().id == &"river" and guard.supplies == 3, "collecting the three supplies advances to the river")
	_teleport(guard.moreno, guard.river_point + Vector2(0.3, 0.0))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"fortin" and guard.balsa != null, "reaching the river launches the raft")
	check(guard.moreno.stunned and guard.moreno in guard.passengers, "Moreno and his party board the raft for the river escape")
	_teleport(guard.balsa, guard.fort_point + Vector2(0.4, 0.0))
	battle._process(0.05)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "the raft reaching the fort wins m11")
	check(battle.end_text_override.contains("primer parque nacional"), "m11 keeps the original ending after the scripted text")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(13))
	var lost_guard := lost.mission_script as LaFugaScript
	lost_guard.moreno.take_damage(100000.0)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "m11 is lost when Moreno falls")
	lost.queue_free()

	var raft_lost := _new_battle(Scenarios.campaign_mission(13))
	var raft_guard := raft_lost.mission_script as LaFugaScript
	for point in raft_guard.supply_points:
		_teleport(raft_guard.moreno, point + Vector2(0.3, 0.0))
		raft_lost._process(0.05)
	_teleport(raft_guard.moreno, raft_guard.river_point + Vector2(0.3, 0.0))
	raft_lost._process(0.05)
	raft_guard.balsa.take_damage(100000.0)
	raft_lost._process(0.05)
	check(raft_lost.finished and not raft_lost.won and raft_lost.hud.is_modal_open(), "m11 is lost when the raft breaks on the river")
	raft_lost.queue_free()

func _test_granero_mundo() -> void:
	print("integration: El granero del mundo mission script")
	var battle := _new_battle(Scenarios.campaign_mission(14))
	check(battle.mission_script is GraneroMundoScript, "m12 loads GraneroMundoScript")
	var guard := battle.mission_script as GraneroMundoScript
	check(guard.current_step() != null and guard.current_step().id == &"sow", "m12 starts with the sowing step")
	for offset in [Vector2(-6.0, 1.0), Vector2(-6.0, 4.0), Vector2(-9.0, 3.0), Vector2(-2.0, 7.0)]:
		_place_building(battle, "chacra", battle.player_base + offset)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"sow", "four farms without a granary do not advance")
	_place_building(battle, "silo", battle.player_base + Vector2(2.0, 6.0))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"harvest", "four farms and a silo start the harvest")
	var before := battle.economy.amount(1, "c")
	step(battle, 2.0, 0.1)
	check(battle.economy.amount(1, "c") > before, "the farms produce food during the harvest")
	battle.economy.add(1, "c", 200.0)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"school", "enough grain advances to the school step")
	var escuela := _place_building(battle, "escuela", battle.player_base + Vector2(6.0, -4.0))
	check(escuela != null, "m12 test builds the school")
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"school", "a school without a committee does not advance")
	_place_building(battle, "comite", battle.player_base + Vector2(8.0, -1.0))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"vote" and guard.waves.size() == 2, "the school and committee open the vote and the capangas appear")
	check(guard.school_point.distance_to(escuela.pos_u()) < 0.1, "m12 marks the real school where the vote happens")
	check(guard.waves[0].spot.distance_to(escuela.pos_u()) < 12.0, "m12 capangas march on the real school")
	var voters := 0
	for unit in battle.registry.units:
		if is_instance_valid(unit) and unit.alive and unit.team == 1 and unit.is_worker and voters < 4:
			_teleport(unit, escuela.pos_u() + Vector2(0.3 * float(voters), 0.2))
			voters += 1
	battle._process(0.05)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "four neighbours at the school win m12")
	check(battle.end_text_override.contains("varones argentinos"), "m12 keeps the original ending after the scripted text")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(14))
	lost.player_camp.take_damage(100000.0)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "m12 is lost when the camp is dismantled")
	lost.queue_free()

func _test_agua_hirviendo() -> void:
	print("integration: Agua hirviendo mission script")
	var battle := _new_battle(Scenarios.campaign_mission(2))
	check(battle.mission_script is AguaHirviendoScript, "m03 loads AguaHirviendoScript")
	var guard := battle.mission_script as AguaHirviendoScript
	check(guard.cabildo != null and guard.cabildo.alive, "m03 places the Cabildo to defend")
	check(guard.cabildo != null and guard.cabildo.pos_u().distance_to(guard.retiro_point) > 5.0, "m03 Cabildo does not sit on the Retiro marker")
	check(guard.current_step() != null and guard.current_step().id == &"retiro" and guard.waves.size() == 5, "m03 starts with the Retiro landing")
	var party: Array[Unit] = [guard.liniers]
	for candidate in battle.registry.units:
		if is_instance_valid(candidate) and candidate.alive and candidate.team == 1 and candidate != guard.liniers and party.size() < 4:
			party.append(candidate)
	for unit in party:
		_teleport(unit, guard.retiro_point + Vector2(0.3, 0.0))
	check(not guard._retiro_taken(), "m03 needs the Retiro garrison defeated")
	_kill_units(guard.waves)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"defensa" and guard.waves.size() == 5, "taking the Retiro starts the Defensa")
	check(battle.hud.timer_label.visible and battle.hud.timer_label.text.contains("Resistí"), "m03 shows the Defensa countdown in the HUD")
	_kill_units(guard.waves)
	step(battle, 12.6, 0.1)
	check(guard.second_wave_spawned and guard.waves.size() == 10, "m03 second British wave arrives during the Defensa")
	_kill_units(guard.waves)
	step(battle, 12.0, 0.1)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "holding the Cabildo wins m03")
	check(battle.end_text_override.contains("Whitelocke"), "m03 keeps the original ending after the scripted text")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(2))
	var lost_guard := lost.mission_script as AguaHirviendoScript
	lost_guard.cabildo.take_damage(1000000.0)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "m03 is lost when the Cabildo falls")
	lost.queue_free()

func _test_mayo() -> void:
	print("integration: Mayo mission script")
	var battle := _new_battle(Scenarios.campaign_mission(3))
	check(battle.mission_script is MayoScript, "mayo loads MayoScript")
	var guard := battle.mission_script as MayoScript
	check(guard.current_step() != null and guard.current_step().id == &"plaza", "mayo starts asking for the crowd in the Plaza")
	check(guard.cabildo != null and guard.cabildo.pos_u().distance_to(guard.plaza_point) > 4.0, "mayo Cabildo does not sit on the Plaza marker")
	battle.hud.dialogue_queue.clear()
	battle.hud.dialogue_panel.visible = false
	battle.hud.dialogue_time = 0.0
	battle.hud.show_dialogue("A", "Primera línea", 2.0)
	battle.hud.show_dialogue("B", "Segunda línea", 2.0)
	check(battle.hud.dialogue_text.text.contains("Primera") and battle.hud.dialogue_queue.size() == 1, "HUD queues consecutive dialogue lines")
	step(battle, 2.1, 0.1)
	check(battle.hud.dialogue_text.text.contains("Segunda"), "HUD shows the queued dialogue line next")
	var moved := 0
	for candidate in battle.registry.units:
		if is_instance_valid(candidate) and candidate.alive and candidate.team == 1 and moved < 8:
			_teleport(candidate, guard.plaza_point + Vector2(0.2 * float(moved), 0.1))
			moved += 1
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"cuarteles", "eight neighbours in the Plaza advance to the barracks")
	battle._process(0.05)
	check(not guard.cuartel_done[0] and not guard.cuartel_done[1] and not guard.cuartel_done[2], "mayo barracks do not complete from the Plaza crowd")
	for i in guard.cuartel_points.size():
		var unit := guard.alive_units(1)[0]
		_teleport(unit, guard.cuartel_points[i] + Vector2(0.2, 0.0))
		battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"suipacha" and guard.waves.size() == 5, "visiting the three barracks triggers Suipacha")
	_kill_units(guard.waves)
	battle._process(0.05)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "beating the royalists wins mayo")
	check(battle.end_text_override.contains("Primera Junta"), "mayo keeps the original ending after the scripted text")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(3))
	var lost_guard := lost.mission_script as MayoScript
	lost_guard.cabildo.take_damage(1000000.0)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "mayo is lost when the Cabildo falls")
	lost.queue_free()

func _test_guerra_gaucha() -> void:
	print("integration: La Guerra Gaucha mission script")
	var battle := _new_battle(Scenarios.campaign_mission(6))
	check(battle.mission_script is GuerraGauchaScript, "m06 loads GuerraGauchaScript")
	var guard := battle.mission_script as GuerraGauchaScript
	check(guard.current_step() != null and guard.current_step().id == &"corral", "m06 starts asking for the corral")
	var corral := _place_building(battle, "corral", battle.player_base + Vector2(-7.0, 3.0))
	check(corral != null, "m06 test builds the corral")
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"raid" and guard.waves.size() == 6, "the corral starts the ambush on the Jujuy column")
	_kill_units(guard.waves)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"salta" and guard.waves.size() == 5, "clearing the ambush starts the defence of Salta")
	check(battle.hud.timer_label.visible and battle.hud.timer_label.text.contains("Resistí"), "m06 shows the Salta countdown in the HUD")
	_kill_units(guard.waves)
	step(battle, 12.6, 0.1)
	check(guard.second_wave_spawned and guard.waves.size() == 11, "the second royalist column arrives in Salta")
	_kill_units(guard.waves)
	step(battle, 12.6, 0.1)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "holding Salta wins m06")
	check(battle.end_text_override.contains("La Serna"), "m06 keeps the original ending after the scripted text")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(6))
	var lost_guard := lost.mission_script as GuerraGauchaScript
	lost_guard.guemes.take_damage(100000.0)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "m06 is lost when Güemes falls")
	lost.queue_free()

func _test_pan_y_carne() -> void:
	print("integration: Pan y carne mission script")
	var battle := _new_battle(Scenarios.campaign_mission(10))
	check(battle.mission_script is PanYCarneScript, "m09 loads PanYCarneScript")
	check((battle.mission_script as PanYCarneScript).enemy_roster().is_empty(), "m09 has no enemy roster")
	var guard := battle.mission_script as PanYCarneScript
	check(guard.current_step() != null and guard.current_step().id == &"refugio", "m09 starts with the first winter")
	_place_building(battle, "casagalesa", battle.player_base + Vector2(-6.0, 2.0))
	_place_building(battle, "casagalesa", battle.player_base + Vector2(-6.0, 5.0))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"refugio", "m09 needs food before the first winter ends")
	battle.economy.add(1, "c", 80.0)
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"capilla", "two Welsh houses and food advance to Rawson")
	_place_building(battle, "mastil", battle.player_base + Vector2(3.0, -4.0))
	_place_building(battle, "capilla", battle.player_base + Vector2(2.0, -9.0))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"cosecha", "the mast and chapel advance to the irrigation step")
	_place_building(battle, "acequia", battle.player_base + Vector2(-2.0, 6.0))
	var before := battle.economy.amount(1, "c")
	step(battle, 2.0, 0.1)
	check(battle.economy.amount(1, "c") > before, "the Welsh houses produce food during the harvest step")
	battle.economy.add(1, "c", 150.0)
	battle._process(0.05)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "the first harvest wins m09")
	check(battle.end_text_override.contains("Rachel Jenkins"), "m09 keeps the original ending after the scripted text")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(10))
	_wipe_team(lost, 1)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "m09 is lost when too few colonists remain")
	lost.queue_free()

func _test_curupayti() -> void:
	print("integration: Curupaytí mission script")
	var battle := _new_battle(Scenarios.campaign_mission(11))
	check(battle.mission_script is CurupaytiScript, "curupayti loads CurupaytiScript")
	var guard := battle.mission_script as CurupaytiScript
	check(guard.current_step() != null and guard.current_step().id == &"assault" and guard.waves.size() == 6, "curupayti starts with the assault on the trench")
	var soldiers: Array[Unit] = []
	for candidate in battle.registry.units:
		if is_instance_valid(candidate) and candidate.alive and candidate.team == 1 and candidate.is_military() and soldiers.size() < 4:
			soldiers.append(candidate)
	for unit in soldiers:
		_teleport(unit, guard.trench_point + Vector2(0.3 * float(soldiers.find(unit)), 0.2))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"retreat", "four soldiers at the trench start the retreat")
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"retreat", "curupayti retreat waits for soldiers who reached the trench")
	for unit in soldiers:
		_teleport(unit, guard.rally_point + Vector2(0.3 * float(soldiers.find(unit)), 0.2))
	battle._process(0.05)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "bringing four trench soldiers back wins curupayti")
	check(battle.end_text_override.contains("La trinchera aguanta"), "curupayti keeps the original ending after the scripted text")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(11))
	var lost_guard := lost.mission_script as CurupaytiScript
	for candidate in lost.registry.units.duplicate():
		if is_instance_valid(candidate) and candidate.team == 1 and candidate.alive and candidate.is_military():
			candidate.take_damage(100000.0)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "curupayti is lost when the soldiers are wiped out")
	lost.queue_free()

	var camp_lost := _new_battle(Scenarios.campaign_mission(11))
	camp_lost.player_camp.take_damage(100000.0)
	camp_lost._process(0.05)
	check(camp_lost.finished and not camp_lost.won and camp_lost.hud.is_modal_open(), "curupayti is lost when the allied camp falls")
	camp_lost.queue_free()

func _test_caseros() -> void:
	print("integration: Caseros mission script")
	var battle := _new_battle(Scenarios.campaign_mission(9))
	check(battle.mission_script is CaserosScript, "caseros loads CaserosScript")
	var guard := battle.mission_script as CaserosScript
	check(guard.current_step() != null and guard.current_step().id == &"plaza", "caseros starts with the Pronunciamiento")
	_teleport(guard.urquiza, guard.plaza_point + Vector2(0.3, 0.0))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"army", "bringing Urquiza to the plaza advances to the army")
	_place_building(battle, "cuartel", battle.player_base + Vector2(5.0, 4.0))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"army", "m06 needs ten soldiers in the Ejército Grande")
	battle.spawn_unit(1, "fusilero", battle.player_base + Vector2(-2.0, 5.0))
	battle.spawn_unit(1, "fusilero", battle.player_base + Vector2(-1.0, 5.0))
	battle._process(0.05)
	check(guard.current_step() != null and guard.current_step().id == &"caseros" and guard.waves.size() == 5, "the army ready starts Caseros")
	_kill_units(guard.waves)
	step(battle, 12.6, 0.1)
	check(guard.second_wave_spawned and guard.waves.size() == 11, "the second federal wave arrives at Caseros")
	_kill_units(guard.waves)
	battle._process(0.05)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "breaking the federal line wins caseros")
	check(battle.end_text_override.contains("Constitución"), "caseros keeps the original ending after the scripted text")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(9))
	var lost_guard := lost.mission_script as CaserosScript
	lost_guard.urquiza.take_damage(100000.0)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "caseros is lost when Urquiza falls")
	lost.queue_free()

func _test_real_routes() -> void:
	print("integration: real routes without teleports or forced kills")
	var m05 := _new_battle(Scenarios.campaign_mission(5))
	var s05 := m05.mission_script as SanLorenzoScript
	var waited := 0.0
	while s05.current_step() != null and s05.current_step().id == &"wait" and waited < 10.0:
		m05._process(0.1)
		waited += 0.1
	check(s05.current_step() != null and s05.current_step().id == &"charge", "m05 real route reaches the charge on the clock")
	s05.alive_units(1)[0].order_attack(s05.enemies[0])
	var frames := 0
	while not m05.finished and frames < 1200:
		m05._process(0.05)
		frames += 1
	check(m05.finished and m05.won and s05.current_step() == null, "m05 real combat with normal orders wins without teleports or forced kills")
	check(not is_instance_valid(s05.cabral) or not s05.cabral.alive, "m05 real route still includes Cabral's rescue death")
	m05.queue_free()

	var m07 := _new_battle(Scenarios.campaign_mission(7))
	var s07 := m07.mission_script as ElCruceScript
	var worker: Unit = null
	for candidate in m07.registry.units:
		if is_instance_valid(candidate) and candidate.team == 1 and candidate.alive and candidate.is_worker:
			worker = candidate
			break
	check(worker != null, "m07 real route finds a worker")
	var def: BuildingDef = GameData.building("mastil")
	var cell: Vector2i = m07.grid.nearest_open(Vector2i(int(m07.player_base.x) - 5, int(m07.player_base.y) + 2), 10)
	m07.pay(1, def.cost)
	var site: Building = m07.create_building(1, "mastil", cell, false)
	worker.order_build(site)
	m07.queue_unit(m07.player_camp, "mula")
	frames = 0
	while (not site.complete or s07._mule_count() < 3) and frames < 2400:
		m07._process(0.05)
		frames += 1
	check(site.complete and s07._mule_count() >= 3 and s07.current_step() != null and s07.current_step().id == &"cross", "m07 real route builds the mast and trains a mule through normal orders")
	for unit in s07.alive_units(1):
		unit.order_move(s07.pass_point + Vector2(0.0, 1.0), false)
	frames = 0
	while s07.current_step() != null and s07.current_step().id == &"cross" and frames < 1200:
		m07._process(0.05)
		frames += 1
	check(s07.current_step() != null and s07.current_step().id == &"chacabuco" and s07.enemies.size() == 6, "m07 real route marches to Chile and triggers Chacabuco")
	for unit in s07.alive_units(1):
		if unit.is_worker:
			continue
		var nearest: Unit = null
		var best := 1e9
		for enemy in s07.enemies:
			if is_instance_valid(enemy) and enemy.alive:
				var distance := unit.spot.distance_to(enemy.spot)
				if distance < best:
					best = distance
					nearest = enemy
		if nearest != null:
			unit.order_attack(nearest)
	frames = 0
	while not m07.finished and frames < 2400:
		m07._process(0.05)
		frames += 1
	check(m07.finished and m07.won and s07.current_step() == null, "m07 real combat with normal orders wins without teleports or forced kills")
	m07.queue_free()

func _test_story_narrator() -> void:
	print("integration: story narrator voice")
	Audio.stop_voice()
	var story := load("res://screens/story/story.tscn").instantiate() as Control
	add_child(story)
	story.build({"scenario": Scenarios.campaign_mission(0)})
	check(Audio.current_voice == "m01_i1", "story starts the first narrator voice")
	story._advance()
	check(Audio.current_voice == "m01_i2", "going to the next vignette cuts the voice and starts the new narration")
	Navigator.busy = true
	story._go_campaign()
	check(Audio.current_voice == "m01_i2", "a rejected navigation during a transition does not cut the narrator")
	Navigator.busy = false
	story._go_campaign()
	check(Audio.current_voice == "", "going back to the campaign cuts the narrator")
	story._show_line(0)
	check(Audio.current_voice == "m01_i1", "story restarts the narration on the current vignette")
	story._go_battle()
	check(Audio.current_voice == "", "skipping the story cuts the narrator")
	story.queue_free()
