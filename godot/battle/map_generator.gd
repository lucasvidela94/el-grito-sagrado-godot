class_name MapGenerator
extends RefCounted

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
const PLAYER_BASE_FACTOR := 0.26
const ENEMY_BASE_FACTOR := 0.74
const BASE_CLEARANCE := 11.0
const PROP_OFFSETS: Array[Vector2i] = [Vector2i(4, 2), Vector2i(3, -1), Vector2i(-2, 5), Vector2i(-4, 1), Vector2i(-1, -3), Vector2i(2, 5), Vector2i(-5, 3)]

var battle: BattleScreen
var _rng := RandomNumberGenerator.new()
var _biome := "pampa"

func _init(owner_battle: BattleScreen, scenario: Scenario) -> void:
	battle = owner_battle
	_rng.seed = scenario.seed_value
	_biome = scenario.biome

func populate(scenario: Scenario) -> void:
	var size_f := float(battle.map_size)
	battle.player_base = Vector2(floorf(size_f * PLAYER_BASE_FACTOR), floorf(size_f * (1.0 - PLAYER_BASE_FACTOR)))
	battle.enemy_base = Vector2(floorf(size_f * ENEMY_BASE_FACTOR), floorf(size_f * (1.0 - ENEMY_BASE_FACTOR)))
	battle.economy.set_wallet(1, scenario.player.resources)
	battle.economy.set_wallet(2, scenario.enemy.resources)
	_spawn_base(1, battle.player_base, scenario.player)
	_spawn_base(2, battle.enemy_base, scenario.enemy)
	_scatter_wild()
	for type_key in scenario.player.units:
		battle._spawn_unit(1, type_key, battle.player_base + Vector2(-1.6 + _rng.randf_range(-1.6, 1.6), 4.6 + _rng.randf_range(-0.8, 1.4)))
	for type_key in scenario.enemy.units:
		battle._spawn_unit(2, type_key, battle.enemy_base + Vector2(-1.4 + _rng.randf_range(-1.6, 1.6), 4.4 + _rng.randf_range(-0.8, 1.2)))

func _spawn_base(team_id: int, center: Vector2, side: Scenario.Side) -> void:
	for i in side.buildings.size():
		var type_key := side.buildings[i]
		if not GameData.has_building(type_key):
			continue
		var def: BuildingDef = GameData.building(type_key)
		var footprint := def.size
		var top_left := Vector2i(int(center.x) - footprint / 2, int(center.y) - footprint / 2)
		if i > 0:
			top_left = _find_prop_slot(center, footprint, i)
			if top_left.x < 0:
				continue
		var building := battle._create_building(team_id, type_key, top_left, true)
		if i == 0:
			if team_id == 1:
				battle.player_camp = building
			else:
				battle.enemy_camp = building

func _find_prop_slot(center: Vector2, footprint: int, index: int) -> Vector2i:
	var offset := PROP_OFFSETS[(index - 1) % PROP_OFFSETS.size()]
	for ring in 4:
		var spot := center + Vector2(offset.x + ring * 2, offset.y)
		var candidate := Vector2i(int(spot.x) - footprint / 2, int(spot.y) - footprint / 2)
		if battle.grid.can_place(candidate, footprint):
			return candidate
	return Vector2i(-1, -1)

func _scatter_wild() -> void:
	var wood_list: Array = WOOD_KINDS.get(_biome, WOOD_KINDS["pampa"])
	var food_list: Array = FOOD_KINDS.get(_biome, FOOD_KINDS["pampa"])
	for base_pos in [battle.player_base, battle.enemy_base]:
		for i in 7:
			_place_near(str(wood_list[i % wood_list.size()]), base_pos, 7.0, 13.0)
		for i in 4:
			_place_near(str(food_list[i % food_list.size()]), base_pos, 6.0, 12.0)
		for i in 3:
			_place_near("piedra", base_pos, 9.0, 15.0)
		if base_pos == battle.player_base:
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
		var distance := _rng.randf_range(min_radius, max_radius)
		var point := center + Vector2(cos(angle) * distance, sin(angle) * distance)
		var cell := Vector2i(floori(point.x), floori(point.y))
		if battle.grid.in_bounds(cell) and not battle.grid.is_solid(cell):
			battle._spawn_node(type_key, Vector2(cell.x + 0.5, cell.y + 0.5))
			return

func _place_random(type_key: String) -> void:
	for attempt in 10:
		var cell := Vector2i(_rng.randi_range(2, battle.map_size - 3), _rng.randi_range(2, battle.map_size - 3))
		if battle.grid.is_solid(cell):
			continue
		if absf(float(cell.x) - battle.player_base.x) + absf(float(cell.y) - battle.player_base.y) < BASE_CLEARANCE:
			continue
		if absf(float(cell.x) - battle.enemy_base.x) + absf(float(cell.y) - battle.enemy_base.y) < BASE_CLEARANCE:
			continue
		battle._spawn_node(type_key, Vector2(cell.x + 0.5, cell.y + 0.5))
		return
