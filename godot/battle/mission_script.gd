class_name MissionScript
extends RefCounted

class Step extends RefCounted:
	var id: StringName
	var objective := ""
	var enter: Callable = Callable()
	var done: Callable = Callable()
	var exit: Callable = Callable()
	var timeout := 0.0
	var on_timeout: Callable = Callable()

var battle: BattleScreen
var steps: Array[Step] = []
var watches: Array[Dictionary] = []
var actors: Dictionary = {}
var victory_text := ""
var timer_label := ""
var timer_total := 0.0
var timer_remaining := 0.0
var index := -1
var step_time := 0.0
var elapsed := 0.0
var started := false
var finished := false
var _transitioned := false

func setup(owner_battle: BattleScreen) -> void:
	battle = owner_battle

func build() -> void:
	pass

func start() -> void:
	started = true
	_enter_next()

func tick(delta: float) -> void:
	if not started or finished:
		return
	elapsed += delta
	_transitioned = false
	for watch in watches:
		if bool(watch.get("fired", false)) and bool(watch.get("once", true)):
			continue
		var when: Callable = watch["when"]
		if not when.is_valid() or not bool(when.call()):
			continue
		watch["fired"] = true
		var action: Callable = watch["action"]
		if action.is_valid():
			action.call()
		if finished or _transitioned:
			return
	if index < 0 or index >= steps.size():
		return
	var step: Step = steps[index]
	step_time += delta
	if timer_label != "":
		timer_remaining = maxf(0.0, timer_total - step_time)
	if step.done.is_valid() and bool(step.done.call()):
		if not finished and not _transitioned:
			_complete_step()
		return
	if step.timeout > 0.0 and step_time >= step.timeout:
		step_time = 0.0
		if step.on_timeout.is_valid():
			step.on_timeout.call()
		elif not finished:
			lose("Se terminó el tiempo.")

func add_step(id: StringName, objective: String, enter: Callable = Callable(), done: Callable = Callable(), timeout: float = 0.0, on_timeout: Callable = Callable(), exit_callable: Callable = Callable()) -> void:
	var step := Step.new()
	step.id = id
	step.objective = objective
	step.enter = enter
	step.done = done
	step.exit = exit_callable
	step.timeout = timeout
	step.on_timeout = on_timeout
	steps.append(step)

func watch(when: Callable, action: Callable, once: bool = true) -> void:
	watches.append({"when": when, "action": action, "once": once, "fired": false})

func current_step() -> Step:
	if index >= 0 and index < steps.size():
		return steps[index]
	return null

func step_index(id: StringName) -> int:
	for i in steps.size():
		if steps[i].id == id:
			return i
	return -1

func go_to(id: StringName) -> void:
	var target := step_index(id)
	if target < 0:
		return
	if index >= 0 and index < steps.size():
		var step: Step = steps[index]
		if step.exit.is_valid():
			step.exit.call()
		if finished:
			return
	index = target - 1
	_enter_next()

func _complete_step() -> void:
	var step: Step = steps[index]
	if step.exit.is_valid():
		step.exit.call()
	if finished:
		return
	_enter_next()

func _enter_next() -> void:
	index += 1
	step_time = 0.0
	timer_label = ""
	timer_total = 0.0
	timer_remaining = 0.0
	_transitioned = true
	if index >= steps.size():
		win()
		return
	var step: Step = steps[index]
	battle.hud.set_objective(step.objective)
	if step.enter.is_valid():
		step.enter.call()

func show_timer(label: String, total: float) -> void:
	timer_label = label
	timer_total = total
	timer_remaining = total

func say(speaker: String, text: String, seconds: float = 4.5) -> void:
	battle.hud.show_dialogue(speaker, text, seconds)

func spawn_group(team_id: int, unit_types: Array, point: Vector2, spread: float = 2.2) -> Array[Unit]:
	var spawned: Array[Unit] = []
	var count := unit_types.size()
	for i in count:
		var angle := TAU * float(i) / float(maxi(1, count))
		var offset := Vector2(cos(angle), sin(angle)) * (spread if count > 1 else 0.0)
		var target := point + offset
		var cell: Vector2i = battle.grid.nearest_open(Vector2i(floori(target.x), floori(target.y)), 8)
		var spot := Vector2(cell.x + 0.5, cell.y + 0.5) if cell.x >= 0 else point
		spawned.append(battle.spawn_unit(team_id, str(unit_types[i]), spot))
	return spawned

func alive_units(team_id: int) -> Array[Unit]:
	var out: Array[Unit] = []
	for unit in battle.registry.units:
		if is_instance_valid(unit) and unit.alive and unit.team == team_id:
			out.append(unit)
	return out

func reached(team_id: int, point: Vector2, radius: float) -> bool:
	for unit in battle.registry.units:
		if is_instance_valid(unit) and unit.alive and unit.team == team_id and unit.spot.distance_to(point) <= radius:
			return true
	return false

func camp_lost() -> bool:
	if battle.player_camp == null:
		return true
	if not is_instance_valid(battle.player_camp):
		return true
	return not battle.player_camp.alive

func wave_cleared(wave_units: Array[Unit]) -> bool:
	for unit in wave_units:
		if is_instance_valid(unit) and unit.alive:
			return false
	return true

func players_wiped() -> bool:
	if not alive_units(1).is_empty():
		return false
	for building in battle.registry.buildings:
		if is_instance_valid(building) and building.alive and building.team == 1 and not building.queue.is_empty():
			return false
	return true

func add_beacon(point: Vector2, color: Color = Style.GOLD) -> Sprite2D:
	return battle.add_beacon(point, color, "farol")

func has_building(team_id: int, type_key: String, complete_only: bool = true) -> bool:
	return building_count(team_id, type_key, complete_only) > 0

func building_count(team_id: int, type_key: String, complete_only: bool = true) -> int:
	var total := 0
	for building in battle.registry.buildings:
		if not is_instance_valid(building) or not building.alive or building.team != team_id:
			continue
		if building.type_key != type_key:
			continue
		if complete_only and not building.complete:
			continue
		total += 1
	return total

func spawn_building(team_id: int, type_key: String, center: Vector2, radius: int = 10) -> Building:
	var def: BuildingDef = GameData.building(type_key)
	var base_cell := Vector2i(floori(center.x), floori(center.y)) - Vector2i(def.size / 2, def.size / 2)
	for r in radius:
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var cell := base_cell + Vector2i(dx, dy)
				if battle.can_place(cell, def.size):
					return battle.create_building(team_id, type_key, cell, true)
	push_error("MissionScript.spawn_building could not place %s near %s" % [type_key, str(center)])
	return null

func units_in(team_id: int, point: Vector2, radius: float) -> Array[Unit]:
	var out: Array[Unit] = []
	for unit in battle.registry.units:
		if is_instance_valid(unit) and unit.alive and unit.team == team_id and unit.spot.distance_to(point) <= radius:
			out.append(unit)
	return out

func actor(type_key: String) -> Unit:
	for unit in battle.registry.units:
		if is_instance_valid(unit) and unit.alive and unit.team == 1 and unit.type_key == type_key:
			return unit
	return null

func is_alive(unit: Variant) -> bool:
	if unit == null or not is_instance_valid(unit):
		return false
	return (unit as Unit).alive

func required_buildings() -> Array[String]:
	return []

func enemy_roster() -> Array[String]:
	return []

func win(text: String = "") -> void:
	if finished:
		return
	finished = true
	var lines: Array[String] = []
	var scripted := text if text != "" else victory_text
	if scripted != "":
		lines.append(scripted)
	var original := battle.scenario.victory_text if battle != null and battle.scenario != null else ""
	if original != "" and not lines.has(original):
		lines.append(original)
	battle.finish(true, "\n\n".join(lines))

func lose(text: String = "") -> void:
	if finished:
		return
	finished = true
	battle.finish(false, text)
