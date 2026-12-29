extends Node

var failures: Array[String] = []

func check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		failures.append(label)
		print("  FAIL ", label)

func _ready() -> void:
	_test_grid()
	_test_economy()
	_test_combat()
	_test_waves()
	print("unit tests: result")
	if failures.is_empty():
		print("UNIT TESTS OK")
		get_tree().quit(0)
	else:
		print("UNIT TESTS FAILED: ", failures)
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
	var walled := BattleGrid.new(12)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if dx != 0 or dz != 0:
				walled.block(Vector2i(6 + dx, 6 + dz), owner)
	check(walled.find_path(Vector2(2.5, 6.5), Vector2(6.5, 6.5)).is_empty() or not walled.is_solid(Vector2i(6, 6)), "sealed cell stays blocked")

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
	var attacker_def := UnitDef.new()
	attacker_def.attack = 14.0
	attacker_def.bonus = {"tir": 1.5, "art": 2.2}
	var target_def := UnitDef.new()
	target_def.klass = "tir"
	target_def.armor = 0.0
	var attacker := Unit.new()
	attacker.def = attacker_def
	var target_unit := Unit.new()
	target_unit.def = target_def
	check(is_equal_approx(Combat.damage(attacker, target_unit), 21.0), "bonus vs class applied")
	target_def.klass = "cab"
	target_def.armor = 1.0
	check(is_equal_approx(Combat.damage(attacker, target_unit), 13.0), "armor applied without bonus")
	var building_def := BuildingDef.new()
	building_def.armor = 2.0
	var building := Building.new()
	building.def = building_def
	check(is_equal_approx(Combat.damage(attacker, building), 12.0), "building armor applied")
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
	var idle := WaveDirector.new()
	idle.configure(Scenario.Side.new())
	check(not idle.active() and not idle.advance(999.0), "empty roster never spawns waves")
