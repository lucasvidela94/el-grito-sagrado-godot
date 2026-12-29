extends Control

var _dialog_layer: Control

func build(_args: Dictionary) -> void:
	Audio.play_music("fogon")
	_add_backdrop()
	_add_content()

func _add_backdrop() -> void:
	var bg := Style.texture("res://generated/assets/scenes/fogon.jpg", true)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.01, 0.22)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.05, 0.02, 0.01, 0.86), Color(0.05, 0.02, 0.01, 0.0)])
	var gradient_tex := GradientTexture2D.new()
	gradient_tex.gradient = gradient
	gradient_tex.fill_from = Vector2(0.0, 0.5)
	gradient_tex.fill_to = Vector2(0.78, 0.5)
	gradient_tex.width = 256
	gradient_tex.height = 8
	var shade := TextureRect.new()
	shade.texture = gradient_tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

func _add_content() -> void:
	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 72)
	root.add_theme_constant_override("margin_top", 46)
	root.add_theme_constant_override("margin_right", 72)
	root.add_theme_constant_override("margin_bottom", 40)
	add_child(root)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.custom_minimum_size.x = 460
	column.add_theme_constant_override("separation", 14)
	root.add_child(column)

	var logo := Style.texture("res://generated/assets/ui/titulo.webp")
	logo.custom_minimum_size = Vector2(470, 168)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(logo)
	column.add_child(Style.label("Cuatro siglos de historia argentina, a caballo y a pie", 24, Style.CREAM, "italic"))

	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 10)
	column.add_child(menu)

	var first_row := HBoxContainer.new()
	first_row.add_theme_constant_override("separation", 10)
	menu.add_child(first_row)
	var campaign_button := Style.button("Empezar la campaña", "red", 24)
	campaign_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campaign_button.custom_minimum_size.y = 56
	campaign_button.pressed.connect(func() -> void: Navigator.go("campaign"))
	first_row.add_child(campaign_button)
	var quick_button := Style.button("Ya sé jugar", "wood", 20)
	quick_button.custom_minimum_size = Vector2(150, 56)
	quick_button.pressed.connect(func() -> void: Navigator.go("battle", {"scenario": Scenarios.campaign_mission(0)}))
	first_row.add_child(quick_button)

	var free_button := Style.button("Modo libre", "wood", 24)
	free_button.custom_minimum_size.y = 56
	free_button.pressed.connect(_open_skirmish_dialog)
	menu.add_child(free_button)

	var third_row := HBoxContainer.new()
	third_row.add_theme_constant_override("separation", 10)
	menu.add_child(third_row)
	for entry in [["Códice", "codex"], ["Opciones", "options"], ["Créditos", "credits"]]:
		var button := Style.button(entry[0], "wood", 20)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var target: String = entry[1]
		button.pressed.connect(func() -> void: Navigator.go(target, {"back": "main_menu"}))
		third_row.add_child(button)

	var quit_button := Style.button("Salir", "ghost", 18)
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	menu.add_child(quit_button)

	var hint := Style.label("F11: pantalla completa   ·   Port nativo en Godot", 16, Color(Style.MUTED, 0.85), "italic")
	column.add_child(hint)

	_dialog_layer = Control.new()
	_dialog_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialog_layer.visible = false
	add_child(_dialog_layer)

func _open_skirmish_dialog() -> void:
	for child in _dialog_layer.get_children():
		child.queue_free()
	_dialog_layer.visible = true
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialog_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialog_layer.add_child(center)
	var panel := Style.panel()
	panel.custom_minimum_size.x = 520
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(Style.title("Modo libre", 34))
	box.add_child(Style.wrapped("Una partida contra la computadora en la pampa. Elegí qué tan bravo querés al rival.", 19, Style.CREAM, "regular", 440))
	var descriptions := ["El rival tarda en armarse.", "Crece a tu ritmo y ataca seguido.", "No perdona: junta más rápido y pega más fuerte."]
	for level in 3:
		var button := Style.button("%s — %s" % [Scenarios.SKIRMISH_NAMES[level], descriptions[level]], "red" if level == 1 else "wood", 19)
		button.pressed.connect(func() -> void: Navigator.go("battle", {"scenario": Scenarios.skirmish(level)}))
		box.add_child(button)
	var back := Style.button("Volver", "ghost", 18)
	back.pressed.connect(func() -> void: _dialog_layer.visible = false)
	box.add_child(back)
