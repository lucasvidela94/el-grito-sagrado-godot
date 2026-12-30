class_name ElCruceScript
extends MissionScript

const ARMY: Array[String] = ["realista", "realista", "realistab", "realistab", "realistac", "realistac"]
const PASS_OFFSET := Vector2(-12.0, -7.0)
const PASS_RADIUS := 3.4
const PASS_COLUMN := 4
const MULES_NEEDED := 3

var enemies: Array[Unit] = []
var pass_point := Vector2.ZERO
var san_martin: Unit = null
var ohiggins: Unit = null

func build() -> void:
	victory_text = "La columna cruzó los Andes y venció en Chacabuco: el camino a Santiago quedó abierto."
	pass_point = battle.player_base + PASS_OFFSET
	add_beacon(pass_point, Style.GOLD)
	san_martin = actor("sanmartin")
	ohiggins = actor("ohiggins")
	add_step(&"prepare", "Prepará el cruce: levantá un mástil con la bandera y reuní 3 mulas.", _say_prepare, _ready_to_cross)
	add_step(&"cross", "Cruzá la cordillera: llevá a San Martín y a la columna a la marca de Chile.", _say_cross, _column_at_pass)
	add_step(&"chacabuco", "Vencé a Maroto en Chacabuco: quebrá la línea realista.", _say_chacabuco, _battle_won)
	watch(camp_lost, _on_camp_lost)
	watch(players_wiped, _on_wiped)
	watch(func() -> bool: return not is_alive(san_martin), _on_san_martin_dead)
	watch(func() -> bool: return not is_alive(ohiggins), _on_ohiggins_dead)

func required_buildings() -> Array[String]:
	return ["mastil"]

func enemy_roster() -> Array[String]:
	return ARMY.duplicate()

func _say_prepare() -> void:
	say("Beltrán", "¿Quieren alas para los cañones? ¡Pues alas tendrán! Y una bandera para el ejército.")

func _mule_count() -> int:
	var total := 0
	for unit in battle.registry.units:
		if is_instance_valid(unit) and unit.alive and unit.team == 1 and unit.type_key == "mula":
			total += 1
	return total

func _ready_to_cross() -> bool:
	return has_building(1, "mastil") and _mule_count() >= MULES_NEEDED

func _say_cross() -> void:
	say("San Martín", "El que se aparta de las mulas se congela. El que corre se queda sin aire. Despacio y juntos.")

func _column_at_pass() -> bool:
	return is_alive(san_martin) and san_martin.spot.distance_to(pass_point) <= PASS_RADIUS and units_in(1, pass_point, PASS_RADIUS + 1.0).size() >= PASS_COLUMN

func _say_chacabuco() -> void:
	say("San Martín", "Maroto está al pie de la cuesta. Los dos juntos; si va uno solo, lo muelen.")
	enemies = spawn_group(2, ARMY, pass_point + Vector2(-4.0, -5.0), 2.0)
	for enemy in enemies:
		enemy.order_move(pass_point, true)

func _battle_won() -> bool:
	return wave_cleared(enemies)

func _on_camp_lost() -> void:
	lose("El campamento del Plumerillo cayó: sin base, la montaña gana.")

func _on_wiped() -> void:
	lose("La cordillera se quedó con el ejército. Las mulas habían avisado.")

func _on_san_martin_dead() -> void:
	lose("Sin San Martín no hay plan, y sin plan la montaña gana.")

func _on_ohiggins_dead() -> void:
	say("San Martín", "Cayó O'Higgins al pie de la cuesta, y el ataque se deshizo.")
	lose("Cayó O'Higgins al pie de la cuesta, y el ataque se deshizo.")
