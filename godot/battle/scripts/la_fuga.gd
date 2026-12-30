class_name LaFugaScript
extends MissionScript

const CENTINELAS: Array[String] = ["lancero", "lancero", "lancero"]
const SUPPLY_OFFSETS: Array[Vector2] = [Vector2(5.0, -2.0), Vector2(-7.0, -1.0), Vector2(6.0, 5.0)]
const SUPPLY_LINES: Array[String] = ["Cincha del corral.", "Palos de sauce, junto al arroyo.", "La lata, escondida entre las piedras."]
const RIVER_OFFSET := Vector2(12.0, -8.0)
const RIVER_RADIUS := 3.2
const FORT_OFFSET := Vector2(15.0, 9.0)
const FORT_RADIUS := 3.4

var waves: Array[Unit] = []
var supply_points: Array[Vector2] = []
var supply_done: Array[bool] = [false, false, false]
var river_point := Vector2.ZERO
var fort_point := Vector2.ZERO
var moreno: Unit = null
var balsa: Unit = null
var passengers: Array[Unit] = []
var supplies := 0

func build() -> void:
	victory_text = "La balsa llegó al fortín de la Confluencia: el lago y la libreta quedaron salvados."
	river_point = battle.player_base + RIVER_OFFSET
	fort_point = battle.player_base + FORT_OFFSET
	add_beacon(river_point, Style.GOLD)
	add_beacon(fort_point, Style.GOLD)
	moreno = actor("moreno")
	for offset in SUPPLY_OFFSETS:
		var point := battle.player_base + offset
		supply_points.append(point)
		add_beacon(point, Style.CREAM)
	add_step(&"supplies", "Prepará la fuga: llegá con tus hombres a las 3 marcas para juntar cinchas, palos y la lata.", _say_supplies, _supplies_ready)
	add_step(&"river", "Llegá con Moreno a la balsa del Limay (marca dorada).", _say_river, _at_river)
	add_step(&"fortin", "Bajá el río con Moreno y su gente hasta el fortín de la Confluencia.", _say_fortin, _balsa_arrived)
	watch(players_wiped, _on_wiped)
	watch(func() -> bool: return not is_alive(moreno), _on_moreno_dead)
	watch(func() -> bool: return balsa != null and not is_alive(balsa), _on_balsa_lost)

func enemy_roster() -> Array[String]:
	return CENTINELAS.duplicate()

func tick(delta: float) -> void:
	if started and not finished:
		var step := current_step()
		if step != null and step.id == &"supplies":
			for i in supply_points.size():
				if not supply_done[i] and reached(1, supply_points[i], 2.2):
					supply_done[i] = true
					supplies += 1
					say("Moreno", SUPPLY_LINES[i])
		if step != null and step.id == &"fortin" and is_alive(balsa):
			for passenger in passengers:
				if is_alive(passenger):
					passenger.spot = balsa.spot
					passenger.position = balsa.position
	super.tick(delta)

func _say_supplies() -> void:
	say("Moreno", "Gavino, anotá la hora, la altura y el viento. Y buscá lo que haga falta para la balsa.")

func _supplies_ready() -> bool:
	return supplies >= supply_points.size()

func _say_river() -> void:
	say("Moreno", "Ocho días de febrero: preparar la fuga sin que nadie sospeche.")

func _at_river() -> bool:
	return is_alive(moreno) and moreno.spot.distance_to(river_point) <= RIVER_RADIUS

func _say_fortin() -> void:
	balsa = battle.spawn_unit(1, "balsa", river_point)
	balsa.order_move(fort_point)
	passengers.clear()
	for unit in alive_units(1):
		if unit == balsa:
			continue
		unit.stunned = true
		unit.visible = false
		passengers.append(unit)
	waves = spawn_group(2, CENTINELAS, river_point + Vector2(-7.0, 5.0), 1.8)
	for enemy in waves:
		enemy.order_move(fort_point, true)
	say("Moreno", "Siete días de río y dos a pie. Un fortín en la Confluencia nos espera.")

func _balsa_arrived() -> bool:
	return is_alive(balsa) and balsa.spot.distance_to(fort_point) <= FORT_RADIUS

func _on_wiped() -> void:
	lose("Los centinelas descubrieron a la partida.")

func _on_moreno_dead() -> void:
	lose("Cayó Moreno: sin él, los apuntes del lago no sirven de nada.")

func _on_balsa_lost() -> void:
	lose("La balsa se deshizo en los rápidos, con los apuntes y con todo.")
