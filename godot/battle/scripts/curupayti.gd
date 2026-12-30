class_name CurupaytiScript
extends MissionScript

const PARAGUAYOS: Array[String] = ["paraguayo", "paraguayo", "paraguayo", "paraguayo", "paraguayoc", "paraguayoc"]
const TRENCH_OFFSET := Vector2(12.0, -8.0)
const TRENCH_RADIUS := 6.0
const RALLY_OFFSET := Vector2(-5.0, 6.0)
const RALLY_RADIUS := 5.0
const SOLDIERS_NEEDED := 4
const MIN_SOLDIERS := 3

var waves: Array[Unit] = []
var trench_point := Vector2.ZERO
var rally_point := Vector2.ZERO
var trench_veterans: Dictionary = {}

func build() -> void:
	victory_text = "La trinchera de Curupaytí resistió: los aliados se replegaron con sus heridos."
	trench_point = battle.player_base + TRENCH_OFFSET
	rally_point = battle.player_base + RALLY_OFFSET
	add_beacon(trench_point, Style.ENEMY_COLOR)
	add_beacon(rally_point, Style.GOLD)
	add_step(&"assault", "Avanzá a la trinchera de Curupaytí: llevá 4 soldados a la marca roja.", _say_assault, _at_trench)
	add_step(&"retreat", "La trinchera resiste: volvé con 4 soldados al campamento (marca dorada).", _say_retreat, _at_rally)
	watch(camp_lost, _on_camp_lost)
	watch(players_wiped, _on_wiped)
	watch(func() -> bool: return _soldiers_alive() < MIN_SOLDIERS, _on_army_broken)

func required_buildings() -> Array[String]:
	return []

func enemy_roster() -> Array[String]:
	return PARAGUAYOS.duplicate()

func tick(delta: float) -> void:
	if started and not finished:
		var step := current_step()
		if step != null and (step.id == &"assault" or step.id == &"retreat"):
			for unit in units_in(1, trench_point, TRENCH_RADIUS):
				if unit.is_military():
					trench_veterans[unit.get_instance_id()] = true
	super.tick(delta)

func _say_assault() -> void:
	say("Mitre", "Zanja al frente, y carpas para los enfermos. La trinchera está ahí.")
	waves = spawn_group(2, PARAGUAYOS, trench_point + Vector2(3.0, -2.0), 2.0)
	for enemy in waves:
		enemy.order_move(trench_point, true)

func _soldiers_alive() -> int:
	var total := 0
	for unit in alive_units(1):
		if unit.is_military():
			total += 1
	return total

func _soldiers_in(point: Vector2, radius: float) -> int:
	var total := 0
	for unit in units_in(1, point, radius):
		if unit.is_military():
			total += 1
	return total

func _at_trench() -> bool:
	return _soldiers_in(trench_point, TRENCH_RADIUS) >= SOLDIERS_NEEDED

func _say_retreat() -> void:
	say("Nicasio", "La trinchera no se toma. A los heridos sí se los puede traer. ¡Hay que volver!")

func _at_rally() -> bool:
	var total := 0
	for unit in units_in(1, rally_point, RALLY_RADIUS):
		if unit.is_military() and trench_veterans.has(unit.get_instance_id()):
			total += 1
	return total >= SOLDIERS_NEEDED

func _on_camp_lost() -> void:
	lose("El campamento aliado cayó: sin base, la columna no tiene a dónde volver.")

func _on_wiped() -> void:
	lose("La trinchera se tragó a la columna aliada.")

func _on_army_broken() -> void:
	lose("Quedaron demasiado pocos soldados para seguir peleando en Curupaytí.")
