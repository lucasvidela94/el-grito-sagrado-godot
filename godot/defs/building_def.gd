class_name BuildingDef
extends RefCounted

var id: StringName = &""
var display_name := ""
var description := ""
var size := 2
var max_hp := 100.0
var armor := 0.0
var cost: Dictionary = {}
var build_time := 10.0
var pop := 0
var drop_kinds := ""
var trains: Array[String] = []
var techs: Array[String] = []
var attack := 0.0
var attack_range := 0.0
var cooldown := 2.0
var sprite_key := ""
var soft := false
var wall := false
var farm := false
var water := false

static func from_dict(key: StringName, raw: Dictionary) -> BuildingDef:
	var def := BuildingDef.new()
	def.id = key
	def.display_name = str(raw.get("n", str(key)))
	def.description = str(raw.get("d", ""))
	def.size = int(raw.get("size", 2))
	def.max_hp = float(raw.get("hp", 100))
	def.armor = float(raw.get("arm", 0))
	for cost_key in raw.get("cost", {}).keys():
		def.cost[str(cost_key)] = float(raw["cost"][cost_key])
	def.build_time = maxf(1.0, float(raw.get("t", 10)))
	def.pop = int(raw.get("pop", 0))
	def.drop_kinds = str(raw.get("drop", ""))
	for unit_id in raw.get("trains", []):
		def.trains.append(str(unit_id))
	for tech_id in raw.get("techs", []):
		def.techs.append(str(tech_id))
	def.attack = float(raw.get("atk", 0))
	def.attack_range = float(raw.get("rng", 0))
	def.cooldown = float(raw.get("cd", 2))
	def.sprite_key = str(raw.get("as", str(key)))
	def.soft = int(raw.get("soft", 0)) != 0
	def.wall = int(raw.get("wall", 0)) != 0
	def.farm = int(raw.get("farm", 0)) != 0
	def.water = int(raw.get("waterB", 0)) != 0 or key == &"muelle" or key == &"bocatoma"
	return def
