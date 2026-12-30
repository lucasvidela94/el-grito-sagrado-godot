class_name Scenarios
extends RefCounted

const SKIRMISH_NAMES := ["Tranquila", "Pareja", "Brava"]
const MUSIC_MAP := {
	"cruce": "andina", "fiesta": "tango", "pampa": "criolla", "campo": "criolla", "milonga": "criolla",
	"ciudad": "tango", "puerto": "tango", "guerra": "batalla", "combate": "batalla", "carga": "batalla",
	"sigilo": "tension", "noche": "tension", "final": "triunfo", "relato": "fogon", "cuento": "fogon",
	"gauchos": "fogon", "rio": "mar", "paz": "calma", "marcha": "andina",
}
const DEFAULT_BUILD := ["rancho", "cuartel", "fogon", "cruz", "palenque", "mangrullo"]
const DEFAULT_WORKER := "aldeano"
const MISSION_PLANS := {
	"m01": {"mode": "script", "script": "m01", "enemy_empty": true,
		"objective": "Levantá una cruz en el campamento (20 de madera) y juntá víveres.",
		"player_trains": {"campamento": ["marinero", "leal"]}},
	"m02": {"mode": "script", "script": "m02", "enemy_empty": true,
		"player_resources": {"c": 60.0, "m": 120.0, "p": 30.0, "l": 40.0},
		"objective": "Pasá hambre: juntá 120 de comida en el fuerte."},
	"m03": {"mode": "script", "script": "m03", "enemy_empty": true,
		"objective": "Tomá el Retiro: llevá a Liniers y su tropa a la marca y vencé a la guarnición inglesa.",
		"player_units": ["liniers", "guemesj", "pedraza", "patricio", "patricio", "pardos", "pardos", "miliciano", "miliciano", "husar", "canon", "aldeano", "aldeano", "aldeano", "aldeano"],
		"player_buildings": ["campamento", "fogon", "rancho"],
		"player_build": ["campamento", "rancho", "molino", "obraje", "cuartel", "caballeriza", "maestranza", "mangrullo", "fogon"],
		"player_trains": {"campamento": ["aldeano"], "cuartel": ["patricio", "pardos", "miliciano"], "caballeriza": ["husar"], "maestranza": ["canon"]},
		"player_resources": {"c": 200.0, "m": 220.0, "p": 80.0, "l": 80.0}},
	"mayo": {"mode": "script", "script": "mayo", "enemy_empty": true,
		"objective": "Reuní al pueblo en la Plaza: llevá 8 personas a la marca del Cabildo.",
		"player_units": ["french", "beruti", "castelli", "aldeano", "aldeano", "aldeano", "aldeano", "miliciano", "miliciano", "fusilero", "fusilero"],
		"player_buildings": ["campamento", "fogon"],
		"player_build": ["campamento", "rancho", "cuartel", "fogon", "cruz", "palenque", "mangrullo"],
		"player_trains": {"campamento": ["aldeano"], "cuartel": ["miliciano", "fusilero"]},
		"player_resources": {"c": 200.0, "m": 180.0, "p": 60.0, "l": 60.0}},
	"m04": {"mode": "script", "script": "m04", "enemy_empty": true,
		"objective": "Cargá la caravana: juntá 220 de comida y llevá a Belgrano a la salida (marca dorada).",
		"player_units": ["belgrano", "aldeano", "aldeano", "aldeano", "aldeano", "miliciano", "fusilero", "gaucho"],
		"player_buildings": ["campamento", "fogon"],
		"player_build": ["campamento", "rancho", "molino", "obraje", "cuartel", "caballeriza", "mangrullo", "fogon"],
		"player_trains": {"campamento": ["aldeano"], "cuartel": ["miliciano", "fusilero"], "caballeriza": ["gaucho"]},
		"player_resources": {"c": 150.0, "m": 220.0, "p": 40.0, "l": 120.0}},
	"m05": {"mode": "script", "script": "m05", "enemy_empty": true,
		"objective": "Esperá el desembarco realista frente al convento.",
		"player_units": ["sanmartin", "cabral", "granadero", "granadero", "granadero", "granadero", "granadero", "granadero"],
		"player_buildings": [], "player_build": [], "player_trains": {}},
	"m06": {"mode": "script", "script": "m06", "enemy_empty": true,
		"objective": "Prepará la guerrilla: levantá un corral para los Infernales.",
		"player_units": ["guemes", "infernal", "infernal", "gaucho", "gaucho", "gaucho", "aldeano", "aldeano", "aldeano", "aldeano"],
		"player_buildings": ["campamento", "fogon", "rancho"],
		"player_build": ["campamento", "rancho", "obraje", "corral", "mangrullo", "fogon", "palenque"],
		"player_trains": {"campamento": ["aldeano", "gaucho"], "corral": ["gaucho", "infernal"]},
		"player_resources": {"c": 300.0, "m": 260.0, "p": 60.0, "l": 60.0}},
	"m07": {"mode": "script", "script": "m07", "enemy_empty": true,
		"objective": "Prepará el cruce: levantá un mástil con la bandera y reuní 3 mulas.",
		"player_units": ["sanmartin", "ohiggins", "soler", "lasheras", "aldeano", "aldeano", "aldeano", "liberto", "liberto", "fusilero", "granadero", "mula", "mula"],
		"player_buildings": ["campamento", "fogon"],
		"player_build": ["campamento", "rancho", "molino", "obraje", "cuartel", "caballeriza", "maestranza", "mastil", "mangrullo", "fogon"],
		"player_trains": {"campamento": ["aldeano", "mula"], "cuartel": ["liberto", "fusilero"], "caballeriza": ["granadero"], "maestranza": ["canon"]},
		"player_resources": {"c": 420.0, "m": 420.0, "p": 120.0, "l": 160.0}},
	"m08": {"mode": "script", "script": "m08", "enemy_empty": true,
		"objective": "Levantá 3 baterías frente al río para frenar a la flota.",
		"player_units": ["mansilla", "aldeano", "aldeano", "aldeano", "aldeano", "federal", "federal", "federal", "federalc"],
		"player_buildings": ["campamento", "fogon"],
		"player_build": ["campamento", "rancho", "obraje", "cuartel", "caballeriza", "mangrullo", "bateria", "palenque", "fogon", "maestranza"],
		"player_trains": {"campamento": ["aldeano"], "cuartel": ["federal"], "caballeriza": ["federalc"], "maestranza": ["canon"]},
		"player_resources": {"c": 420.0, "m": 620.0, "p": 480.0, "l": 320.0}},
	"caseros": {"mode": "script", "script": "caseros", "enemy_empty": true,
		"objective": "Llevá a Urquiza a la plaza de Entre Ríos (marca dorada) para el Pronunciamiento.",
		"player_units": ["urquiza", "sarmiento", "gaucho", "gaucho", "gaucho", "fusilero", "fusilero", "canon", "aldeano", "aldeano"],
		"player_buildings": ["campamento", "fogon", "rancho"],
		"player_build": ["campamento", "rancho", "casa", "obraje", "cuartel", "caballeriza", "maestranza", "mangrullo", "fogon"],
		"player_trains": {"campamento": ["aldeano"], "cuartel": ["fusilero"], "caballeriza": ["gaucho"], "maestranza": ["canon"]},
		"player_resources": {"c": 340.0, "m": 300.0, "p": 140.0, "l": 160.0}},
	"m09": {"mode": "script", "script": "m09", "enemy_name": "El desierto", "enemy_empty": true,
		"objective": "Pasá el primer invierno: juntá 250 de comida y levantá 2 casas galesas.",
		"player_units": ["lewis", "colono", "colono", "colono", "colono", "colono", "colono", "colono"],
		"player_buildings": ["campamento", "fogon"],
		"player_build": ["campamento", "casagalesa", "fogon", "mastil", "capilla", "molino", "obraje", "acequia", "corral"],
		"player_trains": {"campamento": ["colono"], "corral": ["jinetegales"]},
		"player_resources": {"c": 180.0, "m": 220.0, "p": 80.0, "l": 50.0}},
	"curupayti": {"mode": "script", "script": "curupayti", "enemy_empty": true,
		"objective": "Avanzá a la trinchera de Curupaytí: llevá 4 soldados a la marca roja.",
		"player_units": ["mitre65", "dominguito", "candido", "linea65", "linea65", "linea65", "linea65", "gaucho", "gaucho", "aldeano", "aldeano", "aldeano", "aldeano"],
		"player_buildings": ["campamento", "fogon", "rancho"],
		"player_build": ["campamento", "rancho", "hospitalc", "obraje", "bateria", "mangrullo", "fogon", "zanja", "palenque"],
		"player_trains": {"campamento": ["aldeana", "linea65", "gaucho"]},
		"player_resources": {"c": 200.0, "m": 200.0, "p": 80.0, "l": 80.0}},
	"m10": {"mode": "script", "script": "m10", "enemy_empty": true,
		"objective": "Frená el malón: defendé el fortín de las Lanzas de Salinas Grandes.",
		"player_units": ["carmen", "fortinera", "fortinera", "fortinera", "fortinera", "fusilero2", "fusilero2", "milico", "explorador"],
		"player_buildings": ["campamento", "fogon"],
		"player_build": ["campamento", "rancho", "mangrullo", "palenque", "fogon", "cuartel", "caballeriza", "molino", "zanja", "mastil"],
		"player_trains": {"campamento": ["fortinera"], "cuartel": ["fusilero2"], "caballeriza": ["milico", "explorador"]},
		"player_resources": {"c": 220.0, "m": 160.0, "p": 40.0, "l": 60.0}},
	"m11": {"mode": "script", "script": "m11", "enemy_empty": true,
		"objective": "Prepará la fuga: llegá con tus hombres a las 3 marcas para juntar cinchas, palos y la lata.",
		"player_units": ["moreno", "toldero", "aldeano", "aldeano", "aldeano", "mula"],
		"player_buildings": [], "player_build": [], "player_trains": {},
		"player_resources": {"c": 160.0, "m": 100.0, "p": 0.0, "l": 0.0}},
	"m12": {"mode": "script", "script": "m12", "enemy_empty": true,
		"objective": "Sembrá el campo: levantá 4 chacras y un granero (silo).",
		"player_units": ["inmigrante", "inmigrante", "inmigrante", "inmigrante", "inmigrante", "inmigrante"],
		"player_buildings": ["campamento", "fogon"],
		"player_build": ["campamento", "chacra", "silo", "obraje", "conventillo", "estacion", "escuela", "frigorifico", "comite", "fogon"],
		"player_trains": {"campamento": ["inmigrante"]},
		"player_resources": {"c": 260.0, "m": 320.0, "p": 160.0, "l": 80.0}},
}

static func campaign_mission(index: int) -> Scenario:
	var missions: Array = GameData.missions
	if index < 0 or index >= missions.size():
		return skirmish(0)
	var meta: Dictionary = missions[index]
	var id := str(meta.get("id", "m%02d" % (index + 1)))
	var year := int(str(meta.get("year", "1800")))
	var act := int(meta.get("act", 0))
	var base := _base_roster(id, year)
	var narrative: Dictionary = GameData.missions_narrative.get(id, {})
	var roster := base
	if not narrative.is_empty():
		roster = _player_roster_from_narrative(narrative, year)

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
	scenario.music = _music_track("mar" if index == 0 else ("calma" if act < 2 else "criolla"))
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
	for building_id in roster["build"]:
		scenario.player.build.append(str(building_id))
	scenario.player.trains = roster["trains"]
	scenario.player.buildings.append("campamento")
	if roster["build"].has("fogon"):
		scenario.player.buildings.append("fogon")

	scenario.enemy.display_name = "Fuerzas enemigas"
	scenario.enemy.color = Style.ENEMY_COLOR
	for unit_id in base["enemy_units"]:
		scenario.enemy.units.append(str(unit_id))
	scenario.enemy.trains = base["enemy_trains"]
	scenario.enemy.wave_interval = maxf(26.0, 46.0 - index * 1.2)
	scenario.enemy.wave_size = 2 + index / 4
	scenario.enemy.wave_growth = 1 + int(index / 5)
	for unit_id in base["enemy_wave"]:
		scenario.enemy.wave_units.append(str(unit_id))

	if not narrative.is_empty():
		_apply_narrative(scenario, narrative)
	_apply_plan(scenario, id, narrative)
	_apply_enemy_forces(scenario)
	if id == "m01":
		scenario.defeat_text = "El campamento de Magallanes cayó en manos de los amotinados."
	return scenario

static func _apply_enemy_forces(scenario: Scenario) -> void:
	if scenario.mode != "destroy":
		return
	for building_id in ["campamento", "palenque", "palenque"]:
		scenario.enemy.buildings.append(building_id)

static func _apply_plan(scenario: Scenario, id: String, narrative: Dictionary) -> void:
	var plan: Dictionary = MISSION_PLANS.get(id, {})
	if plan.is_empty():
		return
	scenario.mode = str(plan.get("mode", "destroy"))
	scenario.duration = float(plan.get("duration", 0.0))
	scenario.objective = str(plan.get("objective", scenario.objective))
	if plan.has("exit_cell"):
		var exit_pair: Array = plan["exit_cell"]
		scenario.exit_cell = Vector2i(int(exit_pair[0]), int(exit_pair[1]))
	if plan.has("script"):
		scenario.script_id = str(plan["script"])
	if plan.has("player_units"):
		scenario.player.units.clear()
		for unit_id in plan["player_units"]:
			scenario.player.units.append(str(unit_id))
	if plan.has("player_buildings"):
		scenario.player.buildings.clear()
		for building_id in plan["player_buildings"]:
			scenario.player.buildings.append(str(building_id))
	if plan.has("player_build"):
		scenario.player.build.clear()
		for building_id in plan["player_build"]:
			scenario.player.build.append(str(building_id))
	if plan.has("player_trains"):
		scenario.player.trains = plan["player_trains"]
	if plan.has("player_resources"):
		scenario.player.resources = plan["player_resources"]
	if plan.has("enemy_name"):
		scenario.enemy.display_name = str(plan["enemy_name"])
	if bool(plan.get("enemy_empty", false)):
		scenario.enemy.units.clear()
		scenario.enemy.wave_units.clear()
		scenario.enemy.buildings.clear()
	if plan.has("enemy_units"):
		scenario.enemy.units.clear()
		for unit_id in plan["enemy_units"]:
			scenario.enemy.units.append(str(unit_id))
	if plan.has("wave_units"):
		scenario.enemy.wave_units.clear()
		for unit_id in plan["wave_units"]:
			scenario.enemy.wave_units.append(str(unit_id))
	if plan.has("enemy_name_index"):
		var players: Array = narrative.get("players", [])
		var index: int = int(plan["enemy_name_index"])
		if index >= 0 and index < players.size():
			var enemy_name := str(players[index].get("name", ""))
			if enemy_name != "":
				scenario.enemy.display_name = enemy_name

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

static func _apply_narrative(scenario: Scenario, narrative: Dictionary) -> void:
	var players: Array = narrative.get("players", [])
	if players.size() > 0:
		var first: Dictionary = players[0]
		scenario.player.display_name = str(first.get("name", scenario.player.display_name))
		var res: Dictionary = first.get("res", {}) if first.get("res") != null else {}
		if not res.is_empty():
			scenario.player.resources = {
				"c": maxf(float(res.get("c", 80)), 80.0),
				"m": maxf(float(res.get("m", 140)), 140.0),
				"p": maxf(float(res.get("p", 40)), 40.0),
				"l": maxf(float(res.get("l", 40)), 40.0),
			}
	if players.size() > 1:
		scenario.enemy.display_name = str(players[1].get("name", scenario.enemy.display_name))
	var music := _music_track(str(narrative.get("music", "")))
	if music != "":
		scenario.music = music
	scenario.intro_lines = _intro_lines(scenario.id, narrative)
	if str(narrative.get("win_text", "")) != "" and scenario.victory_text == "":
		scenario.victory_text = str(narrative.get("win_text", ""))

static func _intro_lines(id: String, narrative: Dictionary) -> Array[Dictionary]:
	var lines: Dictionary = narrative.get("lines", {})
	var out: Array[Dictionary] = []
	for beam in narrative.get("intro", []):
		var key := str(beam.get("t", ""))
		if not lines.has(key):
			continue
		var entry: Array = lines[key]
		var speaker := str(entry[0]) if entry.size() > 0 else "narradora"
		out.append({
			"key": key,
			"speaker": speaker,
			"name": str(GameData.persona(speaker).get("name", "Narradora")),
			"text": str(entry[1]) if entry.size() > 1 else "",
			"image": str(beam.get("img", "")),
			"voice": "%s_%s" % [id, key],
		})
	return out

static func _music_track(raw: String) -> String:
	if raw == "":
		return ""
	var track: String = MUSIC_MAP.get(raw, raw)
	if ResourceLoader.exists("res://generated/assets/audio/music/%s.mp3" % track):
		return track
	if track == "calma":
		return ""
	return track

static func _player_roster_from_narrative(narrative: Dictionary, year: int) -> Dictionary:
	var players: Array = narrative.get("players", [])
	var first: Dictionary = players[0] if players.size() > 0 else {}
	var allow: Array = first.get("allow", [])
	var extra: Dictionary = first.get("extra", {})
	var swap: Dictionary = first.get("swap", {})
	var workers: Array[String] = []
	var military: Array[String] = []
	var buildable: Array[String] = []
	for entry in allow:
		var id := str(entry)
		if GameData.has_unit(id):
			var unit_def: UnitDef = GameData.unit(id)
			if unit_def.worker:
				workers.append(id)
			elif unit_def.military:
				military.append(id)
		elif GameData.has_building(id):
			var building_def: BuildingDef = GameData.building(id)
			if building_def.farm or building_def.water:
				continue
			buildable.append(id)
	var worker := DEFAULT_WORKER
	if not workers.is_empty():
		worker = workers[0]
	elif swap.has(DEFAULT_WORKER):
		worker = str(swap[DEFAULT_WORKER])
	if not GameData.has_unit(worker):
		worker = DEFAULT_WORKER
	if military.is_empty():
		military = _fallback_military(year)
	if buildable.is_empty():
		for building_id in DEFAULT_BUILD:
			buildable.append(building_id)
	var build: Array[String] = ["campamento"]
	if not buildable.has("fogon"):
		buildable.append("fogon")
	for building_id in buildable:
		if not build.has(building_id):
			build.append(building_id)

	var trains: Dictionary = {"campamento": [worker]}
	for building_id in build:
		var trainable: Array[String] = []
		if extra.has(building_id):
			for entry in extra[building_id]:
				var unit_id := str(entry)
				if GameData.has_unit(unit_id) and not trainable.has(unit_id):
					trainable.append(unit_id)
		elif building_id != "campamento":
			for unit_id in GameData.building(building_id).trains:
				if GameData.has_unit(unit_id) and not trainable.has(unit_id) and not GameData.unit(unit_id).worker:
					trainable.append(unit_id)
		if not trainable.is_empty():
			trains[building_id] = trainable

	var has_military_trainer := false
	for building_id in trains.keys():
		for unit_id in trains[building_id]:
			if GameData.unit(str(unit_id)).military:
				has_military_trainer = true
	if not has_military_trainer:
		if not build.has("cuartel"):
			build.append("cuartel")
		var fallback: Array[String] = []
		for unit_id in military:
			if not fallback.has(unit_id) and fallback.size() < 2:
				fallback.append(unit_id)
		if not fallback.is_empty():
			trains["cuartel"] = fallback
		else:
			trains["cuartel"] = _fallback_military(year)

	var start_units: Array[String] = []
	for i in 4:
		start_units.append(worker)
	for i in 2:
		start_units.append(military[i % military.size()])
	return {
		"start_units": start_units,
		"build": build,
		"trains": trains,
	}

static func _fallback_military(year: int) -> Array[String]:
	if year <= 1810:
		return ["miliciano", "fusilero"]
	if year <= 1853:
		return ["fusilero", "granadero"]
	return ["fusilero", "granadero"]

static func _base_roster(id: String, year: int) -> Dictionary:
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
	if id == "m09" or id == "m11":
		return "patagonia"
	if id == "m04" or id == "m07" or id == "m06":
		return "andes"
	if id == "m08" or id == "m05" or id == "caseros" or id == "m12" or id == "m02" or id == "m03" or id == "mayo":
		return "litoral"
	if year < 1700:
		return "patagonia"
	return "pampa"
