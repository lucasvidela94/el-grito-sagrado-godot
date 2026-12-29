class_name UnitDef
extends RefCounted

var id: StringName = &""
var display_name := ""
var description := ""
var klass := "inf"
var max_hp := 10.0
var attack := 0.0
var armor := 0.0
var attack_range := 0.0
var cooldown := 1.5
var speed := 2.0
var sight := 7.0
var pop := 0
var radius := 0.35
var train_time := 10.0
var gather := 0.0
var build := 0.0
var cost: Dictionary = {}
var bonus: Dictionary = {}
var projectile := ""
var sprite_key := ""
var worker := false
var military := false

static func from_dict(key: StringName, raw: Dictionary) -> UnitDef:
	var def := UnitDef.new()
	def.id = key
	def.display_name = str(raw.get("n", str(key)))
	def.description = str(raw.get("d", ""))
	def.klass = str(raw.get("cls", "inf"))
	def.max_hp = float(raw.get("hp", 10))
	def.attack = float(raw.get("atk", 0))
	def.armor = float(raw.get("arm", 0))
	def.attack_range = float(raw.get("rng", 0))
	def.cooldown = float(raw.get("cd", 1.5))
	def.speed = float(raw.get("spd", 2.0))
	def.sight = float(raw.get("los", 7.0))
	def.pop = int(raw.get("pop", 0))
	def.radius = float(raw.get("r", 0.35))
	def.train_time = float(raw.get("t", 10))
	def.gather = float(raw.get("gather", 0))
	def.build = float(raw.get("build", 0))
	def.cost = _float_dict(raw.get("cost", {}))
	def.bonus = raw.get("bon", {})
	def.projectile = str(raw.get("proj", ""))
	def.sprite_key = str(raw.get("as", str(key)))
	def.worker = def.gather > 0.0
	def.military = def.attack > 0.0 and not def.worker
	return def

static func _float_dict(raw: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key in raw.keys():
		out[str(key)] = float(raw[key])
	return out
