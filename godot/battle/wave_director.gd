class_name WaveDirector
extends RefCounted

var interval := 40.0
var timer := 40.0
var base_size := 2
var growth := 0
var units: Array[String] = []
var index := 0

func configure(side: Scenario.Side) -> void:
	interval = maxf(1.0, side.wave_interval)
	timer = interval
	base_size = side.wave_size
	growth = side.wave_growth
	units = side.wave_units.duplicate()
	index = 0

func active() -> bool:
	return not units.is_empty()

func advance(delta: float) -> bool:
	if units.is_empty():
		return false
	timer -= delta
	if timer <= 0.0:
		timer = interval
		return true
	return false

func consume_count() -> int:
	var count := base_size + index * growth
	index += 1
	return count

func next_unit(rng: RandomNumberGenerator) -> String:
	return units[rng.randi() % units.size()]
