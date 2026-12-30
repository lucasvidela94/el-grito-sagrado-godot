class_name GraneroMundoScript
extends MissionScript

const CAPANGAS: Array[String] = ["gaucho", "gaucho"]
const CHACRAS_NEEDED := 4
const HARVEST_TARGET := 420.0
const WHEAT_PER_FARM := 1.6
const VOTERS_NEEDED := 4
const VOTE_RADIUS := 4.0
const SCHOOL_OFFSET := Vector2(6.0, -4.0)
const FIELD_BEAKONS: Array[Vector2] = [Vector2(-7.0, 2.0), Vector2(-7.0, 6.0), Vector2(-3.0, 8.0), Vector2(-11.0, 5.0)]

var waves: Array[Unit] = []
var school_point := Vector2.ZERO

func build() -> void:
	victory_text = "Con el granero lleno, la escuela y el voto secreto, los recién llegados se quedaron: el granero del mundo despertó."
	school_point = battle.player_base + SCHOOL_OFFSET
	add_step(&"sow", "Sembrá el campo: levantá 4 chacras y un granero (silo).", _say_sow, _fields_ready)
	add_step(&"harvest", "Cosechá trigo para embarcar: juntá 420 de comida en el granero.", _say_harvest, _wheat_ready)
	add_step(&"school", "Levantá una escuela y un comité para organizar el voto.", _say_school, _civic_ready)
	add_step(&"vote", "Llevá a 4 vecinos naturalizados a la escuela para que voten (marca dorada).", _start_vote, _voters_ready)
	watch(camp_lost, _on_camp_lost)
	watch(players_wiped, _on_wiped)

func required_buildings() -> Array[String]:
	return ["chacra", "silo", "escuela", "comite"]

func enemy_roster() -> Array[String]:
	return CAPANGAS.duplicate()

func tick(delta: float) -> void:
	if started and not finished and current_step() != null and current_step().id == &"harvest":
		var farms := building_count(1, "chacra")
		battle.economy.add(1, "c", delta * WHEAT_PER_FARM * float(farms))
	super.tick(delta)

func _say_sow() -> void:
	for offset in FIELD_BEAKONS:
		add_beacon(battle.player_base + offset, Style.CREAM)
	say("Nicasio", "Mil ochocientos ochenta y uno. Cada uno trae una valija, una muda de ropa y una dirección mal escrita.")

func _fields_ready() -> bool:
	return building_count(1, "chacra") >= CHACRAS_NEEDED and has_building(1, "silo")

func _say_harvest() -> void:
	say("Rosa", "Con trigo en el granero y el tren al puerto, este lugar deja de ser un campamento.")

func _wheat_ready() -> bool:
	return battle.economy.amount(1, "c") >= HARVEST_TARGET

func _say_school() -> void:
	battle.economy.add(1, "m", 220.0)
	battle.economy.add(1, "p", 100.0)
	battle.economy.add(1, "l", 120.0)
	say("Rosa", "Si nadie nos enseña a leer, siempre vamos a firmar con una cruz.")

func _civic_ready() -> bool:
	return has_building(1, "escuela") and has_building(1, "comite")

func _start_vote() -> void:
	var school := _school_building()
	if school != null:
		school_point = school.pos_u()
	add_beacon(school_point, Style.GOLD)
	waves = spawn_group(2, CAPANGAS, school_point + Vector2(8.0, 4.0), 1.8)
	for enemy in waves:
		enemy.order_move(school_point, true)
	say("Rosa", "Las mesas se arman en la escuela. Los vecinos naturalizados votan; llevemos cuatro antes de que cierren.")

func _school_building() -> Building:
	for building in battle.registry.buildings:
		if is_instance_valid(building) and building.alive and building.team == 1 and building.complete and building.type_key == "escuela":
			return building
	return null

func _voters_ready() -> bool:
	for building in battle.registry.buildings:
		if not is_instance_valid(building) or not building.alive or building.team != 1:
			continue
		if building.type_key != "escuela" or not building.complete:
			continue
		var count := 0
		for unit in units_in(1, building.pos_u(), VOTE_RADIUS):
			if unit.is_worker:
				count += 1
		if count >= VOTERS_NEEDED:
			return true
	return false

func _on_camp_lost() -> void:
	lose("Los dueños del campo desalojaron el campamento antes de las elecciones.")

func _on_wiped() -> void:
	lose("No quedó nadie para sostener la colonia.")
