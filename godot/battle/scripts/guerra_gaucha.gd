class_name GuerraGauchaScript
extends MissionScript

const RAID: Array[String] = ["realista", "realista", "realista", "realistac", "realistac", "realistab"]
const SALTA_1: Array[String] = ["realistac", "realistac", "realista", "realista", "realistab"]
const SALTA_2: Array[String] = ["realistac", "realistac", "realista", "realista", "realista", "realistab"]
const HOLD_SECONDS := 25.0
const SECOND_WAVE_AT := 12.0

var waves: Array[Unit] = []
var guemes: Unit = null
var second_wave_spawned := false

func build() -> void:
	victory_text = "La guerrilla de Güemes desgastó a La Serna y Salta volvió a ser de los gauchos."
	guemes = actor("guemes")
	add_step(&"corral", "Prepará la guerrilla: levantá un corral para los Infernales.", _say_corral, _corral_ready)
	add_step(&"raid", "Emboscada a la columna realista: vencé la partida que sale de Jujuy.", _start_raid, _wave_cleared)
	add_step(&"salta", "Sostené Salta: resistí el avance realista.", _start_salta, _salta_held)
	watch(camp_lost, _on_camp_lost)
	watch(players_wiped, _on_wiped)
	watch(func() -> bool: return not is_alive(guemes), _on_guemes_dead)

func required_buildings() -> Array[String]:
	return ["corral"]

func enemy_roster() -> Array[String]:
	var roster: Array[String] = []
	roster.append_array(RAID)
	roster.append_array(SALTA_1)
	roster.append_array(SALTA_2)
	return roster

func tick(delta: float) -> void:
	super.tick(delta)
	if finished or not started:
		return
	if current_step() != null and current_step().id == &"salta" and not second_wave_spawned and step_time >= SECOND_WAVE_AT:
		second_wave_spawned = true
		var extra := spawn_group(2, SALTA_2, battle.player_base + Vector2(13.0, -2.0), 2.0)
		waves.append_array(extra)
		for enemy in extra:
			enemy.order_move(battle.player_base, true)
		say("Macacha", "Cambiaron la ruta: van por la huella del oeste, pegados a la sierra.")

func _say_corral() -> void:
	say("Güemes", "Miren bien ese ejército, muchachos. Es más grande que nosotros y sabe más de guerra. ¿Qué le falta? Comida.")

func _corral_ready() -> bool:
	return has_building(1, "corral")

func _start_raid() -> void:
	waves = spawn_group(2, RAID, battle.player_base + Vector2(13.0, -5.0), 2.0)
	for enemy in waves:
		enemy.order_move(battle.player_base, true)
	say("Gaucho", "Ahí vienen a juntar pasto y vacas, lo más tranquilos. Cuando pasen por el claro, les salimos.")

func _wave_cleared() -> bool:
	return wave_cleared(waves)

func _start_salta() -> void:
	second_wave_spawned = false
	waves = spawn_group(2, SALTA_1, battle.player_base + Vector2(13.0, 3.0), 2.0)
	for enemy in waves:
		enemy.order_move(battle.player_base, true)
	show_timer("Resistí", HOLD_SECONDS)
	say("Güemes", "Que entren. Una ciudad vacía no se come. Cuando se dispersen a buscar comida, les caemos encima.")

func _salta_held() -> bool:
	return step_time >= HOLD_SECONDS and wave_cleared(waves)

func _on_camp_lost() -> void:
	lose("Los realistas encontraron el campamento y lo quemaron. Algún fogón quedó mal tapado.")

func _on_wiped() -> void:
	lose("La guerrilla se dispersó: nadie quedó en pie en Salta.")

func _on_guemes_dead() -> void:
	lose("Cayó Güemes, y sin él cada partida se volvió a su casa.")
