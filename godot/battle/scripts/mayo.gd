class_name MayoScript
extends MissionScript

const REALISTAS: Array[String] = ["realista", "realista", "realistab", "realistac", "realista"]
const PLAZA_OFFSET := Vector2(5.0, -4.0)
const PLAZA_RADIUS := 4.5
const PLAZA_NEEDED := 8
const CUARTEL_OFFSETS: Array[Vector2] = [Vector2(-10.0, -3.0), Vector2(10.0, -6.0), Vector2(2.0, -11.0)]
const CUARTEL_RADIUS := 2.8

var waves: Array[Unit] = []
var plaza_point := Vector2.ZERO
var cuartel_points: Array[Vector2] = []
var cuartel_done: Array[bool] = [false, false, false]
var cabildo: Building = null

func build() -> void:
	victory_text = "El pueblo llenó la Plaza, los cuarteles se sumaron y Suipacha dio la primera victoria a la Junta."
	plaza_point = battle.player_base + PLAZA_OFFSET
	add_beacon(plaza_point, Style.GOLD)
	cabildo = spawn_building(1, "cabildo", battle.player_base + Vector2(4.0, -5.0), 12)
	for offset in CUARTEL_OFFSETS:
		var point := battle.player_base + offset
		cuartel_points.append(point)
		add_beacon(point, Style.GOLD)
	add_step(&"plaza", "Reuní al pueblo en la Plaza: llevá 8 personas a la marca del Cabildo.", _say_plaza, _plaza_full)
	add_step(&"cuarteles", "Ganá los cuarteles: llegá con tu gente a las 3 marcas doradas.", _say_cuarteles, _cuarteles_won)
	add_step(&"suipacha", "Sostené la Junta: vencé a los realistas en Suipacha.", _spawn_realistas, _realistas_beaten)
	watch(func() -> bool: return cabildo == null or not is_instance_valid(cabildo) or not cabildo.alive, _on_cabildo_lost)
	watch(camp_lost, _on_camp_lost)
	watch(players_wiped, _on_wiped)

func required_buildings() -> Array[String]:
	return []

func enemy_roster() -> Array[String]:
	return REALISTAS.duplicate()

func tick(delta: float) -> void:
	if started and not finished and current_step() != null and current_step().id == &"cuarteles":
		for i in cuartel_points.size():
			if not cuartel_done[i] and reached(1, cuartel_points[i], CUARTEL_RADIUS):
				cuartel_done[i] = true
				say("French", "Un cuartel más que se suma. Sin los cuarteles no hay nada.")
	super.tick(delta)

func _say_plaza() -> void:
	say("French", "Sin los cuarteles no hay nada. Hay que ganarlos uno por uno, antes de que el virrey junte a los jefes.")
	say("Castelli", "El pueblo tiene que verse en la Plaza. Que nos vean.")

func _plaza_full() -> bool:
	return units_in(1, plaza_point, PLAZA_RADIUS).size() >= PLAZA_NEEDED

func _say_cuarteles() -> void:
	say("Beruti", "Patricios, Pardos y Morenos, Arribeños, Húsares: casa por casa, cuartel por cuartel.")

func _cuarteles_won() -> bool:
	for done in cuartel_done:
		if not done:
			return false
	return true

func _spawn_realistas() -> void:
	waves = spawn_group(2, REALISTAS, battle.player_base + Vector2(13.0, -4.0), 2.0)
	for enemy in waves:
		enemy.order_move(battle.player_base, true)
	say("Castelli", "Cayó Sevilla y ya no hay virrey que nos mande. En Suipacha se decide si la Junta sigue.")

func _realistas_beaten() -> bool:
	return wave_cleared(waves)

func _on_cabildo_lost() -> void:
	lose("Cayó el Cabildo: el virrey disolvió la Junta de Mayo.")

func _on_camp_lost() -> void:
	lose("El campamento patriota cayó en manos de los realistas.")

func _on_wiped() -> void:
	lose("No quedó gente en la Plaza para sostener la Junta.")
