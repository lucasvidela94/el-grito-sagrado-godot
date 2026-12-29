extends Control

var _back := "main_menu"

func build(args: Dictionary) -> void:
	_back = str(args.get("back", "main_menu"))
	var dim := ColorRect.new()
	dim.color = Style.BG
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := Style.panel()
	panel.custom_minimum_size.x = 560
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	box.add_child(Style.title("Opciones", 36))
	box.add_child(Style.label("Sonido", 22, Style.GOLD, "bold"))
	box.add_child(_make_slider("Música", "music"))
	box.add_child(_make_slider("Efectos", "sfx"))
	box.add_child(Style.label("Pantalla", 22, Style.GOLD, "bold"))
	var check := CheckButton.new()
	check.text = "Pantalla completa (F11)"
	check.button_pressed = Settings.fullscreen
	check.focus_mode = Control.FOCUS_NONE
	check.add_theme_font_override("font", Style.font("regular"))
	check.add_theme_font_size_override("font_size", 20)
	check.add_theme_color_override("font_color", Style.CREAM)
	check.toggled.connect(func(on: bool) -> void: Settings.set_fullscreen(on))
	box.add_child(check)
	box.add_child(Style.spacer(false, Vector2(0, 6)))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	var test := Style.button("Probar sonido", "wood", 19)
	test.pressed.connect(func() -> void: Audio.sfx("clic", 1.0))
	buttons.add_child(test)
	buttons.add_child(Style.spacer(true))
	var back := Style.button("Volver", "red", 20)
	back.custom_minimum_size.x = 150
	back.pressed.connect(func() -> void: Navigator.go(_back))
	buttons.add_child(back)

func _make_slider(title: String, key: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var name_label := Style.label(title, 20, Style.CREAM, "regular")
	name_label.custom_minimum_size.x = 110
	row.add_child(name_label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = (Settings.music_volume if key == "music" else Settings.sfx_volume) * 100.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size.y = 26
	slider.focus_mode = Control.FOCUS_NONE
	row.add_child(slider)
	var value_label := Style.label("%d%%" % int(slider.value), 18, Style.MUTED, "regular", HORIZONTAL_ALIGNMENT_RIGHT)
	value_label.custom_minimum_size.x = 56
	row.add_child(value_label)
	slider.value_changed.connect(func(value: float) -> void:
		value_label.text = "%d%%" % int(value)
		if key == "music":
			Settings.set_music_volume(value / 100.0)
		else:
			Settings.set_sfx_volume(value / 100.0)
	)
	return row
