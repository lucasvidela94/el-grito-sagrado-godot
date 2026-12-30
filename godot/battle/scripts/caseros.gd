class_name CaserosScript
extends MissionScript

const WAVE_1: Array[String] = ["federal", "federal", "federal", "federalc", "federalc"]
const WAVE_2: Array[String] = ["federal", "federal", "federal", "federalc", "federalc", "federalc"]
const PLAZA_OFFSET := Vector2(6.0, -4.0)
const PLAZA_RADIUS := 3.6
const ARMY_NEEDED := 10
const SECOND_WAVE_AT := 12.0

var waves: Array[Unit] = []
var plaza_point := Vector2.ZERO
var urquiza: Unit = null
var second_wave_spawned := false

func build() -> void:
	victory_text = "El Ejército Grande venció en Caseros: Rosas renunció y se fue a Inglaterra."
	plaza_point = battle.player_base + PLAZA_OFFSET
	add_beacon(plaza_point, Style.GOLD)
	urquiza = actor("urquiza")
	add_step(&"plaza", "Llevá a Urquiza a la plaza de Entre Ríos (marca dorada) para el Pronunciamiento.", _say_plaza, _at_plaza)
	add_step(&"army", "Prepará el Ejército Grande: levantá un cuartel y reuní 10 soldados.", _say_army, _army_ready)
	add_step(&"caseros", "Cruzá el río y vencé a Rosas en Caseros: quebrá la línea federal.", _start_caseros, _caseros_won)
	watch(camp_lost, _on_camp_lost)
	watch(players_wiped, _on_wiped)
	watch(func() -> bool: return not is_alive(urquiza), _on_urquiza_dead)

func required_buildings() -> Array[String]:
	return ["cuartel"]

func enemy_roster() -> Array[String]:
	var roster: Array[String] = []
	roster.append_array(WAVE_1)
	roster.append_array(WAVE_2)
	return roster

func tick(delta: float) -> void:
	super.tick(delta)
	if finished or not started:
		return
	if current_step() != null and current_step().id == &"caseros" and not second_wave_spawned and step_time >= SECOND_WAVE_AT:
		second_wave_spawned = true
		var extra := spawn_group(2, WAVE_2, battle.player_base + Vector2(14.0, 3.0), 2.0)
		waves.append_array(extra)
		for enemy in extra:
			enemy.order_move(battle.player_base, true)
		say("Urquiza", "Ahí los tienen: el Palomar, la casa de Caseros y Rosas en el medio. ¡A la carga!")

func _say_plaza() -> void:
	say("Urquiza", "Todos los años don Juan Manuel renuncia, para que le roguemos que se quede. Este año le voy a decir que sí.")

func _at_plaza() -> bool:
	return is_alive(urquiza) and urquiza.spot.distance_to(plaza_point) <= PLAZA_RADIUS

func _say_army() -> void:
	say("Sarmiento", "Le traigo una imprenta, general. Es un arma de largo alcance.")
	say("Urquiza", "Bienvenido. Ahora junten gauchos y fusileros: el Ejército Grande tiene que cruzar el río.")

func _military_count() -> int:
	var total := 0
	for unit in alive_units(1):
		if unit.is_military():
			total += 1
	return total

func _army_ready() -> bool:
	return has_building(1, "cuartel") and _military_count() >= ARMY_NEEDED

func _start_caseros() -> void:
	second_wave_spawned = false
	waves = spawn_group(2, WAVE_1, battle.player_base + Vector2(14.0, -4.0), 2.0)
	for enemy in waves:
		enemy.order_move(battle.player_base, true)
	say("Urquiza", "Del otro lado está todo lo demás. ¡Que nade el que sabe, y el que no, que se agarre de una cola!")

func _caseros_won() -> bool:
	return second_wave_spawned and wave_cleared(waves)

func _on_camp_lost() -> void:
	lose("El Ejército Grande se deshizo en la pampa: Rosas volvió a quedarse con el mando.")

func _on_wiped() -> void:
	lose("El Ejército Grande se deshizo en Caseros.")

func _on_urquiza_dead() -> void:
	lose("Cayó Urquiza: sin su jefe, el Ejército Grande se dispersa.")
