class_name SantaMariaScript
extends MissionScript

const FOOD_TARGET := 120.0
const QUERANDI_WAVE: Array[String] = ["lancero", "arquero", "boleador"]
const SIEGE_WAVE: Array[String] = ["arquero", "arquero", "boleador", "incendiario"]
const STAND_WAVE: Array[String] = ["arquero", "lancero"]
const FINAL_STAND_SECONDS := 20.0
const ATTACK_OFFSET := Vector2(-9.0, -3.0)
const RALLY_OFFSET := Vector2(0.0, 1.5)

var waves: Array[Unit] = []

func build() -> void:
	victory_text = "El fuerte resiste: la historia sigue hasta la refundación de Buenos Aires en 1580."
	add_step(&"hunger", "Pasá hambre: juntá 120 de comida en el fuerte.", _say_hunger, _food_ready)
	add_step(&"raid", "Los querandíes atacan: repelé la primera oleada.", _spawn_raid, _wave_cleared)
	add_step(&"siege", "Resistí el asedio: llegan flecheros de fuego.", _spawn_siege, _wave_cleared)
	add_step(&"stand", "Aguantá el último ataque hasta la refundación de Garay (1580).", _start_stand, _stand_over)
	watch(camp_lost, _on_camp_lost)
	watch(players_wiped, _on_wiped)

func enemy_roster() -> Array[String]:
	var roster: Array[String] = []
	roster.append_array(QUERANDI_WAVE)
	roster.append_array(SIEGE_WAVE)
	roster.append_array(STAND_WAVE)
	return roster

func _say_hunger() -> void:
	say("Nicasio", "La comida no alcanza. Junten frutos y raíces antes de que sea tarde.")

func _food_ready() -> bool:
	return battle.economy.amount(1, "c") >= FOOD_TARGET

func _spawn_raid() -> void:
	waves = spawn_group(2, QUERANDI_WAVE, battle.player_base + ATTACK_OFFSET, 1.8)
	for enemy in waves:
		enemy.order_move(battle.player_base + RALLY_OFFSET, true)
	say("Nicasio", "¡Querandíes! Vienen por el fuerte. ¡A las armas!")

func _spawn_siege() -> void:
	waves = spawn_group(2, SIEGE_WAVE, battle.player_base + ATTACK_OFFSET + Vector2(2.0, 1.0), 2.0)
	for enemy in waves:
		enemy.order_move(battle.player_base + RALLY_OFFSET, true)
	say("Nicasio", "Flechas de fuego sobre los techos de paja. ¡No dejen que entren!")

func _wave_cleared() -> bool:
	return wave_cleared(waves)

func _start_stand() -> void:
	waves = spawn_group(2, STAND_WAVE, battle.player_base + ATTACK_OFFSET + Vector2(-1.0, -1.0), 1.6)
	for enemy in waves:
		enemy.order_move(battle.player_base + RALLY_OFFSET, true)
	say("Nicasio", "Aguantamos. Años después, Juan de Garay va a refundar esta ciudad.")

func _stand_over() -> bool:
	return step_time >= FINAL_STAND_SECONDS

func _on_camp_lost() -> void:
	lose("Los querandíes arrasaron el fuerte de Santa María del Buen Aire.")

func _on_wiped() -> void:
	lose("No quedó nadie para defender el fuerte.")
