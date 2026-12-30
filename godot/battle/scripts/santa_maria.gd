class_name SantaMariaScript
extends MissionScript

const FOOD_TARGET := 100.0
const QUERANDI_WAVE := ["lancero", "arquero", "boleador"]
const SIEGE_WAVE := ["arquero", "arquero", "boleador", "incendiario"]
const FINAL_STAND_SECONDS := 20.0
const ATTACK_OFFSET := Vector2(-9.0, -3.0)
const RALLY_OFFSET := Vector2(0.0, 1.5)

var waves: Array[Unit] = []
var final_end := 0.0
var final_started := false

func build() -> void:
	add_step(&"hunger", "Pasá hambre: juntá 100 de comida en el fuerte.", _say_hunger, _food_ready)
	add_step(&"raid", "Los querandíes atacan: repelé la primera oleada.", _spawn_raid, _wave_cleared)
	add_step(&"siege", "Resistí el asedio: llegan flecheros de fuego.", _spawn_siege, _wave_cleared)
	add_step(&"stand", "Aguantá hasta la refundación de Garay (1580).", _start_stand, _stand_over)
	watch(_camp_lost, _on_camp_lost)
	watch(func() -> bool: return alive_units(1).is_empty(), _on_wiped)
	watch(_stand_finished, _victory)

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
	for enemy in waves:
		if is_instance_valid(enemy) and enemy.alive:
			return false
	return true

func _start_stand() -> void:
	final_started = true
	final_end = elapsed + FINAL_STAND_SECONDS
	say("Nicasio", "Aguantamos. Años después, Juan de Garay va a refundar esta ciudad.")

func _stand_over() -> bool:
	return final_started and elapsed >= final_end

func _stand_finished() -> bool:
	return current_step() != null and current_step().id == &"stand" and _stand_over()

func _victory() -> void:
	win("El fuerte resiste: la historia sigue hasta la refundación de Buenos Aires en 1580.")

func _camp_lost() -> bool:
	return battle.player_camp == null or not is_instance_valid(battle.player_camp) or not battle.player_camp.alive

func _on_camp_lost() -> void:
	lose("Los querandíes arrasaron el fuerte de Santa María del Buen Aire.")

func _on_wiped() -> void:
	lose("No quedó nadie para defender el fuerte.")
