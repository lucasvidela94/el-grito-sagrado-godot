class_name ObligadoScript
extends MissionScript

const LANDING_1: Array[String] = ["infante_marina", "infante_marina", "infante_marina", "infante_marina"]
const LANDING_2: Array[String] = ["infante_marina", "infante_marina", "infante_marina", "infante_marina", "infante_marina"]
const FINAL_WAVE: Array[String] = ["infante_marina", "infante_marina", "infante_marina", "infante_marina", "infante_marina", "infante_marina"]
const BATTERIES_NEEDED := 3
const BARRAGE_SECONDS := 28.0
const SECOND_WAVE_AT := 12.0
const RIVER_OFFSET := Vector2(9.0, -1.0)
const BATTERY_RADIUS := 7.0

var waves: Array[Unit] = []
var batteries_line := Vector2.ZERO
var second_wave_spawned := false

func build() -> void:
	victory_text = "La flota pasó aguas arriba, pero pagó cara la osadía: Obligado quedó defendida."
	batteries_line = battle.player_base + RIVER_OFFSET
	add_beacon(batteries_line + Vector2(0.0, -4.0), Style.GOLD)
	add_beacon(batteries_line, Style.GOLD)
	add_beacon(batteries_line + Vector2(0.0, 4.0), Style.GOLD)
	add_step(&"batteries", "Levantá 3 baterías frente al río para frenar a la flota.", _say_batteries, _batteries_ready)
	add_step(&"barrage", "Aguantá el cañoneo: repelé las dos oleadas de desembarco.", _start_barrage, _barrage_held)
	add_step(&"beach", "Rechazá el desembarco final en la playa del sur.", _spawn_final, _final_cleared)
	watch(camp_lost, _on_camp_lost)
	watch(players_wiped, _on_wiped)

func required_buildings() -> Array[String]:
	return ["bateria"]

func enemy_roster() -> Array[String]:
	var roster: Array[String] = []
	roster.append_array(LANDING_1)
	roster.append_array(LANDING_2)
	roster.append_array(FINAL_WAVE)
	return roster

func tick(delta: float) -> void:
	super.tick(delta)
	if finished or not started:
		return
	if current_step() != null and current_step().id == &"barrage" and not second_wave_spawned and step_time >= SECOND_WAVE_AT:
		second_wave_spawned = true
		var extra := spawn_group(2, LANDING_2, batteries_line + Vector2(8.0, 2.0), 2.0)
		waves.append_array(extra)
		for enemy in extra:
			enemy.order_move(battle.player_base, true)
		say("Mansilla", "¡Botes en la playa del sur! ¡Infantería, abajo!")

func _say_batteries() -> void:
	say("Mansilla", "Tres baterías arriba y una abajo. La pólvora viene de San Pedro, y viene poca.")

func _batteries_ready() -> bool:
	var total := 0
	for building in battle.registry.buildings:
		if not is_instance_valid(building) or not building.alive or building.team != 1:
			continue
		if building.type_key == "bateria" and building.complete and building.pos_u().distance_to(batteries_line) <= BATTERY_RADIUS:
			total += 1
	return total >= BATTERIES_NEEDED

func _start_barrage() -> void:
	waves.clear()
	second_wave_spawned = false
	show_timer("Resistí", BARRAGE_SECONDS)
	waves = spawn_group(2, LANDING_1, batteries_line + Vector2(8.0, -2.0), 2.0)
	for enemy in waves:
		enemy.order_move(battle.player_base, true)
	say("Mansilla", "¡Considerad el insulto que hacen a la soberanía de la patria! ¡Fuego!")

func _barrage_held() -> bool:
	return step_time >= BARRAGE_SECONDS and wave_cleared(waves)

func _spawn_final() -> void:
	waves = spawn_group(2, FINAL_WAVE, batteries_line + Vector2(8.0, 0.0), 2.2)
	for enemy in waves:
		enemy.order_move(battle.player_base, true)
	say("Mansilla", "Me dieron... No me miren a mí, miren para adelante. ¡Adelante, he dicho!")

func _final_cleared() -> bool:
	return wave_cleared(waves)

func _on_camp_lost() -> void:
	lose("La infantería de marina tomó la barranca y clavó los cañones con la gente adentro.")

func _on_wiped() -> void:
	lose("Se callaron todas las baterías y no quedó nadie en la playa.")
