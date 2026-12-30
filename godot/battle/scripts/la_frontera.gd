class_name LaFronteraScript
extends MissionScript

const MALON: Array[String] = ["weichafe", "weichafe", "weichafe", "weichafe", "boleadorc"]
const AMBUSH: Array[String] = ["weichafe", "weichafe", "weichafe", "boleadorc", "boleadorc"]
const ESCORTS: Array[String] = ["milico", "fusilero2", "fusilero2"]
const ZANJAS_NEEDED := 3
const RIVER_OFFSET := Vector2(-13.0, 7.0)
const RIVER_RADIUS := 3.6
const FLAG_RADIUS := 5.5
const FLAG_SECONDS := 2.0
const MALON_DELAY := 12.0

var waves: Array[Unit] = []
var river_point := Vector2.ZERO
var roca: Unit = null
var malon_launched := false

func build() -> void:
	victory_text = "La columna llegó al río Negro y plantó el mástil: la frontera quedó atrás."
	river_point = battle.player_base + RIVER_OFFSET
	add_beacon(river_point, Style.GOLD)
	add_step(&"malon", "Frená el malón: defendé el fortín de las Lanzas de Salinas Grandes.", _say_malon, _malon_cleared)
	add_step(&"zanja", "Cavá la zanja de Alsina: levantá 3 tramos terminados.", _say_zanja, _trenches_ready)
	add_step(&"river", "Llevá a Roca al río Negro (marca dorada) y rechazá la emboscada.", _start_march, _river_held)
	add_step(&"flag", "Plantá un mástil en la orilla del río Negro para izar la bandera.", _say_flag, _flag_planted)
	watch(camp_lost, _on_camp_lost)
	watch(players_wiped, _on_wiped)
	watch(func() -> bool: return current_step() != null and (current_step().id == &"river" or current_step().id == &"flag") and not is_alive(roca), _on_roca_dead)

func required_buildings() -> Array[String]:
	return ["zanja", "mastil"]

func tick(delta: float) -> void:
	super.tick(delta)
	if finished or not started:
		return
	if current_step() != null and current_step().id == &"malon" and not malon_launched and step_time >= MALON_DELAY:
		malon_launched = true
		for enemy in waves:
			if is_instance_valid(enemy) and enemy.alive:
				enemy.order_move(battle.player_base, true)
		say("Carmen", "¡Polvareda al oeste! ¡Vienen de a caballo, mi sargento!")

func enemy_roster() -> Array[String]:
	var roster: Array[String] = []
	roster.append_array(MALON)
	roster.append_array(AMBUSH)
	return roster

func _say_malon() -> void:
	malon_launched = false
	waves = spawn_group(2, MALON, battle.player_base + Vector2(14.0, -4.0), 2.0)
	say("Carmen", "A ver, criaturas, formen. Somos cuatro gatos, tres fusiles que andan y catorce vacas.")

func _malon_cleared() -> bool:
	return wave_cleared(waves)

func _say_zanja() -> void:
	add_beacon(battle.player_base + Vector2(-8.0, -4.0), Style.CREAM)
	add_beacon(battle.player_base + Vector2(-8.0, 0.0), Style.CREAM)
	add_beacon(battle.player_base + Vector2(-8.0, 4.0), Style.CREAM)
	say("Alsina", "Vengo a cavar una zanja. Dos metros de hondo y tres de ancho.")

func _trenches_ready() -> bool:
	return building_count(1, "zanja") >= ZANJAS_NEEDED

func _start_march() -> void:
	var spot := battle.player_base + Vector2(1.5, 2.5)
	var cell := battle.grid.nearest_open(Vector2i(floori(spot.x), floori(spot.y)), 8)
	roca = battle.spawn_unit(1, "roca", Vector2(cell.x + 0.5, cell.y + 0.5))
	for type_key in ESCORTS:
		var escort_cell := battle.grid.nearest_open(Vector2i(floori(spot.x), floori(spot.y) + 1), 8)
		battle.spawn_unit(1, str(type_key), Vector2(escort_cell.x + 0.5, escort_cell.y + 0.5))
	waves = spawn_group(2, AMBUSH, river_point + Vector2(2.0, -2.0), 2.0)
	for enemy in waves:
		enemy.order_move(river_point, true)
	say("Roca", "El veinticinco de Mayo la bandera se iza en el río Negro. Ni un día más.")

func _river_held() -> bool:
	return is_alive(roca) and roca.spot.distance_to(river_point) <= RIVER_RADIUS and wave_cleared(waves)

func _say_flag() -> void:
	say("Roca", "Planten el mástil. Mañana, con el sol, todos de frente al río.")

func _flag_planted() -> bool:
	if step_time < FLAG_SECONDS:
		return false
	for building in battle.registry.buildings:
		if not is_instance_valid(building) or not building.alive or building.team != 1:
			continue
		if building.type_key == "mastil" and building.complete and building.pos_u().distance_to(river_point) <= FLAG_RADIUS:
			return true
	return false

func _on_camp_lost() -> void:
	lose("Quemaron el fortín. La línea quedó abierta.")

func _on_wiped() -> void:
	lose("El malón arrasó con la guarnición del fortín.")

func _on_roca_dead() -> void:
	lose("Cayó Roca, y la columna pegó la vuelta.")
