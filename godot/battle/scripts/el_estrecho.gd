class_name ElEstrechoScript
extends MissionScript

const MUTINEERS: Array[String] = ["amotinado", "amotinado", "amotinado", "amotinado"]
const WINTER_MUTINEERS: Array[String] = ["amotinado", "amotinado", "amotinado"]
const WINTER_SECONDS := 30.0
const STRAIT_OFFSET := Vector2(-15.0, -8.0)
const STRAIT_RADIUS := 2.6
const RALLY_OFFSET := Vector2(0.0, 1.5)

var waves: Array[Unit] = []
var strait_point := Vector2.ZERO

func build() -> void:
	victory_text = "La partida llegó al oeste: el estrecho se abre y la Armada sale al mar del Sur."
	strait_point = battle.player_base + STRAIT_OFFSET
	battle.add_beacon(strait_point, Style.GOLD)
	add_step(&"cross", "Levantá una cruz terminada en el campamento (20 de madera) y juntá víveres.", _say_cross, _has_cross)
	add_step(&"mutiny", "Motín en San Julián: repelé a los capitanes amotinados.", _spawn_mutineers, _mutiny_cleared)
	add_step(&"winter", "Pasá el invierno: resistí hasta que vuelvan las naves.", _start_winter, _winter_over)
	add_step(&"strait", "Buscá el paso: llevá una partida a la marca dorada del oeste.", _say_strait, _reached_strait)
	watch(camp_lost, _on_camp_lost)
	watch(players_wiped, _on_wiped)

func required_buildings() -> Array[String]:
	return ["cruz"]

func enemy_roster() -> Array[String]:
	var roster: Array[String] = []
	roster.append_array(MUTINEERS)
	roster.append_array(WINTER_MUTINEERS)
	return roster

func _say_cross() -> void:
	say("Nicasio", "Primero una cruz y algo de comer: acá el invierno es largo.")

func _has_cross() -> bool:
	for building in battle.registry.buildings:
		if is_instance_valid(building) and building.alive and building.team == 1 and building.complete and building.type_key == "cruz":
			return true
	return false

func _spawn_mutineers() -> void:
	waves = spawn_group(2, MUTINEERS, battle.player_base + Vector2(-9.0, -2.0), 2.0)
	for enemy in waves:
		enemy.order_move(battle.player_base + RALLY_OFFSET, true)
	say("Pigafetta", "¡Los capitanes se alzaron! Vienen por el mando de la escuadra.")

func _mutiny_cleared() -> bool:
	return wave_cleared(waves)

func _start_winter() -> void:
	waves = spawn_group(2, WINTER_MUTINEERS, battle.player_base + Vector2(-9.0, 3.0), 1.8)
	for enemy in waves:
		enemy.order_move(battle.player_base + RALLY_OFFSET, true)
	say("Nicasio", "Llegó el frío. Si aguantamos hasta que vuelvan las naves, hay paso.")

func _winter_over() -> bool:
	return step_time >= WINTER_SECONDS

func _say_strait() -> void:
	say("Magallanes", "¡Al oeste! Busquen el paso entre los fiordos: el mar del Sur nos espera.")

func _reached_strait() -> bool:
	return reached(1, strait_point, STRAIT_RADIUS)

func _on_camp_lost() -> void:
	lose("El campamento de Magallanes cayó en manos de los amotinados.")

func _on_wiped() -> void:
	lose("No quedó nadie en pie en San Julián.")
