class_name PanYCarneScript
extends MissionScript

const FOOD_FIRST := 250.0
const FOOD_HARVEST := 400.0
const HOUSES_NEEDED := 2
const HARVEST_PER_HOUSE := 0.9

var produce := false

func build() -> void:
	victory_text = "El valle floreció con el agua del canal: llegó la primera cosecha de trigo en el Chubut."
	add_step(&"refugio", "Pasá el primer invierno: juntá 250 de comida y levantá 2 casas galesas.", _say_refugio, _refugio_ready)
	add_step(&"capilla", "Levantá el mástil y la capilla de Rawson.", _say_capilla, _capilla_ready)
	add_step(&"cosecha", "Cavá una acequia y juntá 400 de comida para la primera cosecha.", _say_cosecha, _cosecha_ready)
	watch(camp_lost, _on_camp_lost)
	watch(players_wiped, _on_wiped)

func required_buildings() -> Array[String]:
	return ["casagalesa", "mastil", "capilla", "acequia"]

func enemy_roster() -> Array[String]:
	return []

func tick(delta: float) -> void:
	if started and not finished and current_step() != null and current_step().id == &"cosecha":
		var houses := building_count(1, "casagalesa")
		battle.economy.add(1, "c", delta * HARVEST_PER_HOUSE * float(maxi(1, houses)))
	super.tick(delta)

func _say_refugio() -> void:
	say("Edwyn", "¡Croeso! ¡Bienvenidos! Les cavé unos refugios en el acantilado. Palacios no son. Bueno, casas tampoco.")
	say("Lewis", "El barco con la harina tenía que llegar hace un mes. Sigan mirando el mar, que mirar no cuesta.")

func _refugio_ready() -> bool:
	return battle.economy.amount(1, "c") >= FOOD_FIRST and building_count(1, "casagalesa") >= HOUSES_NEEDED

func _say_capilla() -> void:
	say("Lewis", "En nombre de la República Argentina, este pueblo se va a llamar Rawson. Vamos a cantar.")

func _capilla_ready() -> bool:
	return has_building(1, "mastil") and has_building(1, "capilla")

func _say_cosecha() -> void:
	say("Rachel", "Sembramos como se siembra en Gales. El problema es que en Gales llueve.")
	say("Rachel", "El río está crecido. ¿Y si en vez de esperar la lluvia le abrimos la puerta?")

func _cosecha_ready() -> bool:
	return has_building(1, "acequia") and battle.economy.amount(1, "c") >= FOOD_HARVEST

func _on_camp_lost() -> void:
	lose("La colonia perdió su campamento: en el valle quedan unas paredes de barro y el viento.")

func _on_wiped() -> void:
	lose("Quedaron demasiado pocos para sostener la colonia.")
