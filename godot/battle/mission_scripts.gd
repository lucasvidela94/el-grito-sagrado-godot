class_name MissionScripts
extends RefCounted

static func create(id: String) -> MissionScript:
	match id:
		"m01":
			return ElEstrechoScript.new()
		"m02":
			return SantaMariaScript.new()
		"m05":
			return SanLorenzoScript.new()
	return null
