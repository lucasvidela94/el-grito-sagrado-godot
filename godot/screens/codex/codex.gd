extends Control

var _back := "main_menu"

func build(args: Dictionary) -> void:
	_back = str(args.get("back", "main_menu"))
	Audio.play_music("fogon")
	var dim := ColorRect.new()
	dim.color = Style.BG
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 36)
	root.add_theme_constant_override("margin_top", 22)
	root.add_theme_constant_override("margin_right", 36)
	root.add_theme_constant_override("margin_bottom", 22)
	add_child(root)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	root.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	var back := Style.button("← Volver", "wood", 18)
	back.pressed.connect(func() -> void: Navigator.go(_back))
	header.add_child(back)
	header.add_child(Style.title("Códice", 34))
	header.add_child(Style.spacer(true))
	var count := Style.label("%d personajes" % GameData.people.size(), 20, Style.MUTED, "italic")
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(count)
	column.add_child(header)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	for key in GameData.people.keys():
		grid.add_child(_make_card(str(key), GameData.people[key]))

func _make_card(key: String, person: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.box(Color(Style.BG_SOFT, 0.9), Color("6b4a32"), 1, 8, 10, 8))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	if GameData.portraits.has(key):
		var info: Dictionary = GameData.portraits[key]
		var face := TextureRect.new()
		face.texture = Style.portrait(int(info.get("sheet", 0)), int(info.get("col", 0)), int(info.get("row", 0)))
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		face.custom_minimum_size = Vector2(66, 66)
		row.add_child(face)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	texts.add_child(Style.label(str(person.get("name", key)), 20, Style.CREAM, "bold"))
	texts.add_child(Style.wrapped(str(person.get("role", "")), 16, Style.MUTED, "regular"))
	var years := str(person.get("years", ""))
	if years != "":
		texts.add_child(Style.label(years, 15, Color(Style.GOLD, 0.85), "italic"))
	return card
