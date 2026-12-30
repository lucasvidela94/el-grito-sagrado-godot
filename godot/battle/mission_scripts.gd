class_name MissionScripts
extends RefCounted

static func create(id: String) -> MissionScript:
	match id:
		"m01":
			return ElEstrechoScript.new()
		"m02":
			return SantaMariaScript.new()
		"m04":
			return TierraArrasadaScript.new()
		"m05":
			return SanLorenzoScript.new()
		"m07":
			return ElCruceScript.new()
		"m08":
			return ObligadoScript.new()
		"m10":
			return LaFronteraScript.new()
		"m11":
			return LaFugaScript.new()
		"m12":
			return GraneroMundoScript.new()
	return null
