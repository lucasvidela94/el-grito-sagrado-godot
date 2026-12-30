class_name AguaHirviendoScript
extends MissionScript

const RETIRO: Array[String] = ["casacaroja", "casacaroja", "highlander", "highlander", "dragon"]
const DEFENSE_1: Array[String] = ["casacaroja", "casacaroja", "casacaroja", "casacaroja", "casacaroja"]
const DEFENSE_2: Array[String] = ["dragon", "dragon", "casacaroja", "casacaroja", "casacaroja"]
const RETIRO_OFFSET := Vector2(14.0, -8.0)
const RETIRO_RADIUS := 7.0
const COLUMN := 4
const DEFENSE_SECONDS := 24.0
const SECOND_WAVE_AT := 12.0

var waves: Array[Unit] = []
var retiro_point := Vector2.ZERO
var cabildo: Building = null
var second_wave_spawned := false
var liniers: Unit = null

func build() -> void:
	victory_text = "El Retiro cayó, el Cabildo resistió y Buenos Aires expulsó a los ingleses."
	retiro_point = battle.player_base + RETIRO_OFFSET
	add_beacon(retiro_point, Style.GOLD)
	cabildo = spawn_building(1, "cabildo", battle.player_base + Vector2(5.0, -5.0), 24)
	liniers = actor("liniers")
	add_step(&"retiro", "Tomá el Retiro: llevá a Liniers y su tropa a la marca y vencé a la guarnición inglesa.", _say_retiro, _retiro_taken)
	add_step(&"defensa", "La Defensa: que no caiga el Cabildo. Resistí el ataque inglés.", _start_defense, _defense_held)
	watch(func() -> bool: return cabildo == null or not is_instance_valid(cabildo) or not cabildo.alive, _on_cabildo_lost)
	watch(camp_lost, _on_camp_lost)
	watch(players_wiped, _on_wiped)
	watch(func() -> bool: return not is_alive(liniers), _on_liniers_dead)

func required_buildings() -> Array[String]:
	return []

func enemy_roster() -> Array[String]:
	var roster: Array[String] = []
	roster.append_array(RETIRO)
	roster.append_array(DEFENSE_1)
	roster.append_array(DEFENSE_2)
	return roster

func tick(delta: float) -> void:
	super.tick(delta)
	if finished or not started:
		return
	if current_step() != null and current_step().id == &"defensa" and not second_wave_spawned and step_time >= SECOND_WAVE_AT:
		second_wave_spawned = true
		var extra := spawn_group(2, DEFENSE_2, battle.player_base + Vector2(11.0, 4.0), 2.0)
		waves.append_array(extra)
		for enemy in extra:
			enemy.order_move(battle.player_base, true)
		say("Liniers", "¡Segundo ataque por el sur! ¡La Defensa no afloja!")

func _say_retiro() -> void:
	say("Liniers", "Ahí está Buenos Aires. Primero, el Retiro: en la Plaza de Toros los ingleses guardan sus cañones.")
	waves = spawn_group(2, RETIRO, retiro_point + Vector2(2.0, -2.0), 2.0)
	for enemy in waves:
		enemy.order_move(retiro_point, true)

func _retiro_taken() -> bool:
	if not is_alive(liniers) or liniers.spot.distance_to(retiro_point) > RETIRO_RADIUS:
		return false
	return units_in(1, retiro_point, RETIRO_RADIUS + 1.0).size() >= COLUMN and wave_cleared(waves)

func _start_defense() -> void:
	if cabildo != null and is_instance_valid(cabildo):
		add_beacon(cabildo.pos_u(), Style.GOLD)
	waves = spawn_group(2, DEFENSE_1, battle.player_base + Vector2(11.0, -4.0), 2.0)
	for enemy in waves:
		enemy.order_move(battle.player_base, true)
	second_wave_spawned = false
	show_timer("Resistí", DEFENSE_SECONDS)
	say("Pedraza", "Y ollas al fuego. Agua, aceite, lo que haya, pero que hierva. El que quiera entrar a mi casa, que entre bien cocido.")

func _defense_held() -> bool:
	return step_time >= DEFENSE_SECONDS and wave_cleared(waves)

func _on_cabildo_lost() -> void:
	lose("Cayó el Cabildo. Sobre la plaza vuelve a flamear la bandera inglesa.")

func _on_camp_lost() -> void:
	lose("El campamento de Buenos Aires cayó en manos de los ingleses.")

func _on_wiped() -> void:
	lose("La Reconquista y la Defensa se deshicieron en las calles.")

func _on_liniers_dead() -> void:
	lose("Cayó Liniers: sin su jefe, la Reconquista pierde empuje.")
