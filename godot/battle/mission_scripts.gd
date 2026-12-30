class_name MissionScripts
extends RefCounted

static func create(id: String) -> MissionScript:
	match id:
		"m05":
			return SanLorenzoScript.new()
	return null
