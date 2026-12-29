extends Node

const DATA_DIR := "res://generated/data/"
const SPRITELESS_NODES := ["cueros", "trigal"]

var units: Dictionary = {}
var buildings: Dictionary = {}
var nodes: Dictionary = {}
var techs: Dictionary = {}
var abilities: Dictionary = {}
var eras: Array = []
var resources: Dictionary = {}
var fronts: Array = []
var rotates: Array = []
var acts: Array = []
var missions: Array = []
var people: Dictionary = {}
var portraits: Dictionary = {}
var fichas: Dictionary = {}
var clips: Dictionary = {}
var mission01: Dictionary = {}
var missions_narrative: Dictionary = {}

var _warned: Dictionary = {}

func _ready() -> void:
	var raw := _read_json("game_data.json")
	resources = raw.get("resources", {})
	fronts = raw.get("fronts", [])
	rotates = raw.get("rotates", [])
	techs = raw.get("techs", {})
	abilities = raw.get("abilities", {})
	eras = raw.get("eras", [])
	for id in raw.get("units", {}).keys():
		units[str(id)] = UnitDef.from_dict(StringName(id), raw["units"][id])
	for id in raw.get("buildings", {}).keys():
		buildings[str(id)] = BuildingDef.from_dict(StringName(id), raw["buildings"][id])
	for id in raw.get("nodes", {}).keys():
		nodes[str(id)] = NodeDef.from_dict(StringName(id), raw["nodes"][id])
	var campaign := _read_json("campaign.json")
	acts = campaign.get("acts", [])
	missions = campaign.get("missions", [])
	var chars := _read_json("characters.json")
	people = chars.get("characters", {})
	portraits = chars.get("portraits", {})
	fichas = _read_json("fichas.json")
	clips = _read_json("clips.json")
	mission01 = _read_json("mission_m01.json")
	missions_narrative = _read_json("missions_narrative.json")
	_validate()

func _read_json(file_name: String) -> Dictionary:
	var path := DATA_DIR + file_name
	if not FileAccess.file_exists(path):
		_warn_once("missing:" + file_name, "Missing generated data file: " + path + " (run tools/setup.mjs)")
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		push_error("Invalid JSON data file: " + path)
		return {}
	return parsed

func _validate() -> void:
	for id in units.keys():
		var unit_def: UnitDef = units[id]
		if not fichas.has(unit_def.sprite_key):
			_warn_once("sprite:unit:" + str(id), "Unit %s points to missing sprite %s" % [id, unit_def.sprite_key])
	for id in buildings.keys():
		var building_def: BuildingDef = buildings[id]
		if not fichas.has(building_def.sprite_key):
			_warn_once("sprite:building:" + str(id), "Building %s points to missing sprite %s" % [id, building_def.sprite_key])
		for unit_id in building_def.trains:
			if not units.has(unit_id):
				_warn_once("train:" + str(id) + ":" + unit_id, "Building %s trains unknown unit %s" % [id, unit_id])
	for id in nodes.keys():
		if not fichas.has(str(id)) and not SPRITELESS_NODES.has(str(id)):
			_warn_once("sprite:node:" + str(id), "Resource node %s has no sprite sheet" % id)

func _warn_once(key: String, text: String) -> void:
	if _warned.has(key):
		return
	_warned[key] = true
	push_warning(text)

func unit(id: String) -> UnitDef:
	if not units.has(id):
		_warn_once("unit:" + id, "Unknown unit id: " + id)
		return UnitDef.new()
	return units[id]

func building(id: String) -> BuildingDef:
	if not buildings.has(id):
		_warn_once("building:" + id, "Unknown building id: " + id)
		return BuildingDef.new()
	return buildings[id]

func node(id: String) -> NodeDef:
	if not nodes.has(id):
		_warn_once("node:" + id, "Unknown resource node id: " + id)
		return NodeDef.new()
	return nodes[id]

func has_unit(id: String) -> bool:
	return units.has(id)

func has_building(id: String) -> bool:
	return buildings.has(id)

func persona(id: String) -> Dictionary:
	return people.get(id, {})

func resource_name(key: String) -> String:
	return str(resources.get(key, key))

func act_name(act: Variant) -> String:
	if act is Dictionary:
		return str(act.get("n", ""))
	return str(act)
