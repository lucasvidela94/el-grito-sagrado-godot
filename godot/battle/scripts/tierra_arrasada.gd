class_name TierraArrasadaScript
extends MissionScript

const VANGUARD: Array[String] = ["realista", "realista", "realistab", "realistac", "realistac"]
const RALLY_OFFSET := Vector2(-8.0, -5.0)
const TUCUMAN_OFFSET := Vector2(16.0, -12.0)
const FOOD_TARGET := 220.0
const RALLY_RADIUS := 3.0
const TUCUMAN_RADIUS := 3.2

var waves: Array[Unit] = []
var rally_point := Vector2.ZERO
var tucuman_point := Vector2.ZERO
var belgrano: Unit = null

func build() -> void:
	victory_text = "El Éxodo llegó a Tucumán: Belgrano desobedece la orden de retirarse y el norte se salva."
	rally_point = battle.player_base + RALLY_OFFSET
	tucuman_point = battle.player_base + TUCUMAN_OFFSET
	add_beacon(rally_point, Style.GOLD)
	add_beacon(tucuman_point, Style.GOLD)
	belgrano = actor("belgrano")
	add_step(&"leave", "Cargá la caravana: juntá 220 de comida y llevá a Belgrano a la salida (marca dorada).", _say_leave, _caravan_ready)
	add_step(&"vado", "Abrí el vado del Pasaje: repelé la vanguardia realista.", _spawn_vanguard, _wave_cleared)
	add_step(&"tucuman", "Llegá con Belgrano y su escolta a Tucumán (marca dorada al este).", _say_tucuman, _reached_tucuman)
	watch(func() -> bool: return current_step() != null and current_step().id == &"leave" and camp_lost(), _on_camp_lost)
	watch(players_wiped, _on_wiped)
	watch(func() -> bool: return not is_alive(belgrano), _on_belgrano_dead)

func enemy_roster() -> Array[String]:
	return VANGUARD.duplicate()

func _say_leave() -> void:
	say("Belgrano", "Tenemos que vaciar una ciudad. Lo que se pueda cargar, se carga; lo que no, se quema.")

func _caravan_ready() -> bool:
	if not is_alive(belgrano) or belgrano.spot.distance_to(rally_point) > RALLY_RADIUS:
		return false
	return battle.economy.amount(1, "c") >= FOOD_TARGET

func _spawn_vanguard() -> void:
	waves = spawn_group(2, VANGUARD, battle.player_base + Vector2(9.0, -2.0), 2.0)
	for enemy in waves:
		enemy.order_move(rally_point, true)
	say("Vecina", "¿Y mi casa, general? Ahí nacieron mis siete hijos. La dejo abierta, van a entrar igual.")

func _wave_cleared() -> bool:
	return wave_cleared(waves)

func _say_tucuman() -> void:
	say("Belgrano", "Si usted se va, Tucumán pelea igual, pero pelea sola. Nos quedamos.")

func _reached_tucuman() -> bool:
	if not is_alive(belgrano) or belgrano.spot.distance_to(tucuman_point) > TUCUMAN_RADIUS:
		return false
	return units_in(1, tucuman_point, TUCUMAN_RADIUS + 1.2).size() >= 3

func _on_camp_lost() -> void:
	lose("El campamento cayó: sin base, el Éxodo se deshace en el camino.")

func _on_wiped() -> void:
	lose("No quedó ejército que siguiera a Belgrano.")

func _on_belgrano_dead() -> void:
	lose("Cayó Belgrano. Nadie más podía mantener junto a ese ejército.")
