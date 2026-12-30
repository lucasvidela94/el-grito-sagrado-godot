class_name ElEstrechoScript
extends MissionScript

const MUTINEERS := ["amotinado", "amotinado", "amotinado", "amotinado"]
const WINTER_MUTINEERS := ["amotinado", "amotinado", "amotinado"]
const WINTER_SECONDS := 30.0
const STRAIT_OFFSET := Vector2(-15.0, -8.0)
const STRAIT_RADIUS := 2.6
const RALLY_OFFSET := Vector2(0.0, 1.5)

var waves: Array[Unit] = []
var winter_end := 0.0
var winter_started := false
var strait_point := Vector2.ZERO

func build() -> void:
	strait_point = battle.player_base + STRAIT_OFFSET
	add_step(&"cross", "Levantá una cruz en el campamento (20 de madera) y juntá víveres.", _say_cross, _has_cross)
	add_step(&"mutiny", "Motín en San Julián: repelé a los capitanes amotinados.", _spawn_mutineers, _wave_cleared)
	add_step(&"winter", "Pasá el invierno: resistí hasta que vuelvan las naves.", _start_winter, _winter_over)
	add_step(&"strait", "Buscá el paso: llevá una partida al oeste, hacia el estrecho.", _say_strait, _reached_strait)
	watch(_camp_lost, _on_camp_lost)
	watch(func() -> bool: return alive_units(1).is_empty(), _on_wiped)
	watch(_strait_reached_in_step, _victory)

func _say_cross() -> void:
	say("Nicasio", "Primero una cruz y algo de comer: acá el invierno es largo.")

func _has_cross() -> bool:
	for building in battle.registry.buildings:
		if is_instance_valid(building) and building.alive and building.team == 1 and building.type_key == "cruz":
			return true
	return false

func _spawn_mutineers() -> void:
	waves = spawn_group(2, MUTINEERS, battle.player_base + Vector2(-9.0, -2.0), 2.0)
	for enemy in waves:
		enemy.order_move(battle.player_base + RALLY_OFFSET, true)
	say("Pigafetta", "¡Los capitanes se alzaron! Vienen por el mando de la escuadra.")

func _wave_cleared() -> bool:
	for enemy in waves:
		if is_instance_valid(enemy) and enemy.alive:
			return false
	return true

func _start_winter() -> void:
	winter_started = true
	winter_end = elapsed + WINTER_SECONDS
	waves = spawn_group(2, WINTER_MUTINEERS, battle.player_base + Vector2(-9.0, 3.0), 1.8)
	for enemy in waves:
		enemy.order_move(battle.player_base + RALLY_OFFSET, true)
	say("Nicasio", "Llegó el frío. Si aguantamos hasta que vuelvan las naves, hay paso.")

func _winter_over() -> bool:
	return winter_started and elapsed >= winter_end

func _say_strait() -> void:
	say("Magallanes", "¡Al oeste! Busquen el paso entre los fiordos: el mar del Sur nos espera.")

func _reached_strait() -> bool:
	return reached(1, strait_point, STRAIT_RADIUS)

func _strait_reached_in_step() -> bool:
	return current_step() != null and current_step().id == &"strait" and _reached_strait()

func _victory() -> void:
	win("La partida llegó al oeste: el estrecho se abre y la Armada sale al mar del Sur.")

func _camp_lost() -> bool:
	return battle.player_camp == null or not is_instance_valid(battle.player_camp) or not battle.player_camp.alive

func _on_camp_lost() -> void:
	lose("El campamento de Magallanes cayó en manos de los amotinados.")

func _on_wiped() -> void:
	lose("No quedó nadie en pie en San Julián.")
