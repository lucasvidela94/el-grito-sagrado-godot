class_name Combat
extends RefCounted

static func damage(attacker: Node2D, target: Node2D) -> float:
	var base := 0.0
	var bonus_map: Dictionary = {}
	if attacker is Unit:
		var attacker_unit := attacker as Unit
		base = attacker_unit.def.attack
		bonus_map = attacker_unit.def.bonus
	elif attacker is Building:
		base = (attacker as Building).def.attack
	var target_class := "ed"
	var armor := 0.0
	if target is Unit:
		var target_unit := target as Unit
		target_class = target_unit.def.klass
		armor = target_unit.def.armor
	elif target is Building:
		armor = (target as Building).def.armor
	var multiplier := float(bonus_map.get(target_class, 1.0))
	return maxf(1.0, base * multiplier - armor)
