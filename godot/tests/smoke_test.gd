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

func _ready() -> void:
	var saved_won: Dictionary = Progress.won.duplicate()
	Progress.persistence_enabled = false
	_test_content()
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
	check(Scenarios.campaign_mission(2).enemy.units.has("casacaroja"), "m03 enemy fields British redcoats")
	check(Scenarios.campaign_mission(5).script_id == "m05" and Scenarios.campaign_mission(5).player.units.has("sanmartin"), "m05 is a scripted San Lorenzo mission with San Martín and Cabral")
	check(Scenarios.campaign_mission(8).enemy.units.has("infante_marina"), "m08 enemy is the Anglo-French marine landing")
	check(Scenarios.campaign_mission(11).enemy.units.has("paraguayo"), "curupayti enemy fields Paraguayan infantry")
	check(",".join(Scenarios.campaign_mission(12).enemy.units) == "weichafe,weichafe,boleadorc", "m10 enemy fields Salinas Grandes lancers and boleros")
	check(Scenarios.campaign_mission(13).mode == "reach" and Scenarios.campaign_mission(13).exit_cell == Vector2i(66, 10), "m11 is a reach-the-exit mission")
	check(",".join(Scenarios.campaign_mission(14).enemy.units) == "gaucho,gaucho", "m12 enemy fields only gauchos")
	var m09 := Scenarios.campaign_mission(10)
	check(m09.enemy.display_name == "El desierto" and m09.enemy.units.is_empty() and m09.enemy.wave_units.is_empty() and m09.enemy.buildings.is_empty(), "m09 has no enemy army or base")
	var mode_counts := {"destroy": 0, "survive": 0, "reach": 0}
	var guard_errors: Array[String] = []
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
				if roster.is_empty():
					guard_errors.append(sc.id + ":empty-script-roster")
				for unit_id in roster:
					if not GameData.has_unit(unit_id):
						guard_errors.append(sc.id + ":script-unit:" + unit_id)
	check(mode_counts["destroy"] == 5 and mode_counts["survive"] == 6 and mode_counts["reach"] == 1 and mode_counts["script"] == 3, "mission modes: 5 destroy, 6 survive, 1 reach, 3 script (%s)" % str(mode_counts))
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
	battle.build({"scenario": Scenarios.campaign_mission(2), "auto_start": true})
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
	check(battle.finished, "destroying the enemy camp ends the battle")
	check(battle.hud.is_modal_open(), "victory modal is shown")
	check(Progress.is_won("m03"), "winning a campaign mission marks it as won")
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
	check(battle.finished, "losing the player camp ends the battle")
	check(battle.hud.is_modal_open(), "defeat modal is shown")
	battle.queue_free()
	_test_survival()
	_test_san_lorenzo()
	_test_el_estrecho()
	_test_santa_maria()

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
	check(battle.finished and battle.hud.is_modal_open(), "survival mission ends with victory when time runs out")
	_test_reach()
	battle.queue_free()

func _test_reach() -> void:
	print("integration: reach objective")
	var scenario := Scenarios.campaign_mission(13)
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
	check(battle.finished and battle.hud.is_modal_open(), "reaching the exit mark wins the mission")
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
	battle._process(0.05)
	check(battle.finished and battle.won and battle.hud.is_modal_open(), "m05 ends with victory when the column is broken")
	battle.queue_free()

	var lost := _new_battle(Scenarios.campaign_mission(5))
	_wipe_team(lost, 1)
	lost._process(0.05)
	check(lost.finished and not lost.won and lost.hud.is_modal_open(), "m05 is lost when the granaderos are wiped out")
	lost.queue_free()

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
	site.add_build(1000.0)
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
