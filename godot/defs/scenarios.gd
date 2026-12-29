class_name Scenarios
extends RefCounted

const SKIRMISH_NAMES := ["Tranquila", "Pareja", "Brava"]
const MISSING_SPRITES := ["cueros"]

static func campaign_mission(index: int) -> Scenario:
	var missions: Array = GameData.missions
	if index < 0 or index >= missions.size():
		return skirmish(0)
	var meta: Dictionary = missions[index]
	var id := str(meta.get("id", "m%02d" % (index + 1)))
	var year := int(str(meta.get("year", "1800")))
	var act := int(meta.get("act", 0))
	var roster := _roster(id, year)
	var scenario := Scenario.new()
	scenario.id = id
	scenario.index = index
	scenario.title = str(meta.get("title", ""))
	scenario.subtitle = str(meta.get("figure", ""))
	scenario.year = str(meta.get("year", ""))
	scenario.date = str(meta.get("date", ""))
	scenario.place = str(meta.get("place", ""))
	scenario.brief = str(meta.get("summary", ""))
	scenario.play = str(meta.get("play", ""))
	scenario.objective = "Destruí el campamento enemigo."
	scenario.music = "mar" if index == 0 else ("calma" if act < 2 else "criolla")
	scenario.biome = _biome(id, year)
	scenario.seed_value = year * 31 + index * 7 + 11
	scenario.map_size = 76
	scenario.victory_text = str(meta.get("ending", ""))
	scenario.defeat_text = "El campamento cayó en manos enemigas."

	scenario.player.display_name = "Fuerzas propias"
	scenario.player.color = Style.PLAYER_COLOR
	scenario.player.resources = {"c": 120.0, "m": 160.0, "p": 40.0, "l": 60.0}
	for unit_id in roster["start_units"]:
		scenario.player.units.append(str(unit_id))
	for building_id in roster["start_buildings"]:
		scenario.player.buildings.append(str(building_id))
	for building_id in roster["build"]:
		scenario.player.build.append(str(building_id))
	scenario.player.trains = roster["trains"]

	scenario.enemy.display_name = "Fuerzas enemigas"
	scenario.enemy.color = Style.ENEMY_COLOR
	for unit_id in roster["enemy_units"]:
		scenario.enemy.units.append(str(unit_id))
	var enemy_buildings: Array = ["campamento", "palenque", "mangrullo"] if index == 0 else ["campamento", "palenque", "palenque", "mangrullo"]
	for building_id in enemy_buildings:
		scenario.enemy.buildings.append(str(building_id))
	scenario.enemy.trains = roster["enemy_trains"]
	scenario.enemy.wave_interval = maxf(26.0, 46.0 - index * 1.2)
	scenario.enemy.wave_size = 2 + index / 4
	scenario.enemy.wave_growth = 1 + int(index / 5)
	for unit_id in roster["enemy_wave"]:
		scenario.enemy.wave_units.append(str(unit_id))

	if id == "m01":
		_apply_mission_01(scenario)
	return scenario

static func skirmish(difficulty: int) -> Scenario:
	var level := clampi(difficulty, 0, 2)
	var scenario := Scenario.new()
	scenario.id = "skirmish"
	scenario.index = -1
	scenario.title = "Modo libre"
	scenario.subtitle = "Escaramuza contra la computadora"
	scenario.year = "1810"
	scenario.place = "Pampa abierta"
	scenario.brief = "Una partida rápida contra la computadora. Juntá recursos, levantá tu ejército y destruí el campamento enemigo."
	scenario.objective = "Destruí el campamento enemigo."
	scenario.music = "criolla"
	scenario.biome = "pampa"
	scenario.seed_value = int(Time.get_unix_time_from_system()) % 100000 + 17
	scenario.map_size = 76
	scenario.victory_text = "El campamento enemigo quedó en ruinas."
	scenario.defeat_text = "Tu campamento cayó en manos enemigas."
	scenario.difficulty = level
	scenario.difficulty_name = SKIRMISH_NAMES[level]

	scenario.player.display_name = "Fuerzas propias"
	scenario.player.color = Style.PLAYER_COLOR
	scenario.player.resources = {"c": 150.0, "m": 200.0, "p": 60.0, "l": 80.0}
	for unit_id in ["aldeano", "aldeano", "aldeano", "miliciano", "miliciano", "fusilero"]:
		scenario.player.units.append(unit_id)
	for building_id in ["campamento", "fogon"]:
		scenario.player.buildings.append(building_id)
	for building_id in ["rancho", "cuartel", "fogon", "cruz", "palenque", "mangrullo", "campamento"]:
		scenario.player.build.append(building_id)
	scenario.player.trains = {"campamento": ["aldeano"], "cuartel": ["miliciano", "fusilero"]}

	scenario.enemy.display_name = "Fuerzas enemigas"
	scenario.enemy.color = Style.ENEMY_COLOR
	for unit_id in ["miliciano", "miliciano", "fusilero", "fusilero"]:
		scenario.enemy.units.append(unit_id)
	for building_id in ["campamento", "palenque", "palenque", "mangrullo"]:
		scenario.enemy.buildings.append(building_id)
	scenario.enemy.trains = {"campamento": ["miliciano"]}
	scenario.enemy.wave_interval = [52.0, 40.0, 30.0][level]
	scenario.enemy.wave_size = [1, 2, 3][level]
	scenario.enemy.wave_growth = [0, 1, 2][level]
	for unit_id in ["miliciano", "fusilero"]:
		scenario.enemy.wave_units.append(unit_id)
	return scenario

static func _apply_mission_01(scenario: Scenario) -> void:
	var data01: Dictionary = GameData.mission01
	var players: Array = data01.get("players", [])
	if players.size() > 0:
		scenario.player.display_name = str(players[0].get("name", scenario.player.display_name))
		var res: Dictionary = players[0].get("res", {})
		scenario.player.resources = {
			"c": float(res.get("c", 80)),
			"m": float(res.get("m", 60)) + 120.0,
			"p": 30.0,
			"l": float(res.get("l", 60)),
		}
	if players.size() > 1:
		scenario.enemy.display_name = str(players[1].get("name", scenario.enemy.display_name))
	scenario.music = str(data01.get("music", "mar"))
	scenario.objective = "Sofocá el motín: destruí el campamento de los capitanes amotinados."
	scenario.defeat_text = "El campamento de Magallanes cayó en manos de los amotinados."
	scenario.intro_lines = _intro_lines(data01)

static func _intro_lines(data01: Dictionary) -> Array[Dictionary]:
	var lines: Dictionary = data01.get("lines", {})
	var intro: Array = data01.get("intro", [])
	var out: Array[Dictionary] = []
	for beam in intro:
		var key := str(beam.get("t", ""))
		if lines.has(key):
			var entry: Array = lines[key]
			var speaker := str(entry[0]) if entry.size() > 0 else "narradora"
			var text := str(entry[1]) if entry.size() > 1 else ""
			out.append({"speaker": speaker, "name": str(GameData.persona(speaker).get("name", "Narradora")), "text": text})
	return out

static func _roster(id: String, year: int) -> Dictionary:
	if id == "m01":
		return {
			"start_units": ["marinero", "marinero", "marinero", "marinero", "leal", "leal"],
			"start_buildings": ["campamento", "fogon"],
			"build": ["rancho", "fogon", "cruz", "palenque", "mangrullo", "campamento"],
			"trains": {"campamento": ["marinero", "leal"]},
			"enemy_units": ["amotinado", "amotinado", "amotinado", "leal"],
			"enemy_trains": {"campamento": ["amotinado"]},
			"enemy_wave": ["amotinado", "leal"],
		}
	if id == "m02":
		return {
			"start_units": ["aldeano", "aldeano", "aldeano", "aldeano", "leal", "leal"],
			"start_buildings": ["campamento", "fogon"],
			"build": ["rancho", "fogon", "cruz", "palenque", "mangrullo", "campamento"],
			"trains": {"campamento": ["aldeano", "leal"]},
			"enemy_units": ["leal", "leal", "leal"],
			"enemy_trains": {"campamento": ["leal"]},
			"enemy_wave": ["leal"],
		}
	if year <= 1810:
		return {
			"start_units": ["aldeano", "aldeano", "aldeano", "aldeano", "miliciano", "miliciano"],
			"start_buildings": ["campamento", "fogon"],
			"build": ["rancho", "cuartel", "fogon", "cruz", "palenque", "mangrullo", "campamento"],
			"trains": {"campamento": ["aldeano"], "cuartel": ["miliciano", "fusilero"]},
			"enemy_units": ["miliciano", "miliciano", "fusilero"],
			"enemy_trains": {"campamento": ["miliciano"]},
			"enemy_wave": ["miliciano", "fusilero"],
		}
	if year <= 1853:
		return {
			"start_units": ["aldeano", "aldeano", "aldeano", "aldeano", "fusilero", "fusilero", "granadero"],
			"start_buildings": ["campamento", "fogon"],
			"build": ["rancho", "cuartel", "fogon", "cruz", "palenque", "mangrullo", "campamento"],
			"trains": {"campamento": ["aldeano"], "cuartel": ["fusilero", "granadero"]},
			"enemy_units": ["fusilero", "fusilero", "granadero"],
			"enemy_trains": {"campamento": ["fusilero"]},
			"enemy_wave": ["fusilero", "granadero"],
		}
	return {
		"start_units": ["aldeano", "aldeano", "aldeano", "aldeano", "fusilero", "fusilero", "granadero", "granadero"],
		"start_buildings": ["campamento", "fogon"],
		"build": ["rancho", "cuartel", "fogon", "cruz", "palenque", "mangrullo", "campamento"],
		"trains": {"campamento": ["aldeano"], "cuartel": ["fusilero", "granadero"]},
		"enemy_units": ["fusilero", "fusilero", "granadero", "granadero"],
		"enemy_trains": {"campamento": ["fusilero"]},
		"enemy_wave": ["fusilero", "granadero"],
	}

static func _biome(id: String, year: int) -> String:
	if id == "m01" or id == "m09" or id == "m11":
		return "patagonia"
	if id == "m04" or id == "m07" or id == "m06":
		return "andes"
	if id == "m08" or id == "m05" or id == "caseros" or id == "m12":
		return "litoral"
	if year < 1700:
		return "patagonia"
	return "pampa"
