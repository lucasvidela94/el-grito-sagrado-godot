class_name WorldOverlay
extends Node2D

var markers: Array = []

func add_marker(world_px: Vector2, color: Color) -> void:
	markers.append({"pos": world_px, "color": color, "age": 0.0})
	queue_redraw()

func _process(delta: float) -> void:
	if markers.is_empty():
		return
	for marker in markers:
		marker["age"] = float(marker["age"]) + delta
	markers = markers.filter(func(m: Dictionary) -> bool: return float(m["age"]) < 0.55)
	queue_redraw()

func _draw() -> void:
	for marker in markers:
		var age := float(marker["age"])
		var radius := 10.0 + age * 26.0
		var color: Color = marker["color"]
		color.a = clampf(1.0 - age / 0.55, 0.0, 1.0) * 0.9
		draw_set_transform(marker["pos"], 0.0, Vector2(1.0, 0.6))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, color, 3.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
