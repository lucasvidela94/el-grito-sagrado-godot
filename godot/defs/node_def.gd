class_name NodeDef
extends RefCounted

var id: StringName = &""
var display_name := ""
var kind := "m"
var amount := 100.0
var soft := false
var sprite_key := ""

static func from_dict(key: StringName, raw: Dictionary) -> NodeDef:
	var def := NodeDef.new()
	def.id = key
	def.display_name = str(raw.get("n", str(key)))
	def.kind = str(raw.get("r", "m"))
	def.amount = float(raw.get("amt", 100))
	def.soft = int(raw.get("soft", 0)) != 0
	def.sprite_key = str(key)
	return def
