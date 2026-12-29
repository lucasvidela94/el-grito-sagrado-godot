extends Control

var _missions: Array = []
var _acts: Array = []
var _act_buttons: Array[Button] = []
var _list_box: VBoxContainer
var _detail_box: VBoxContainer
var _selected := 0
var _act := 0

func build(_args: Dictionary) -> void:
	Audio.play_music("fogon")
	_missions = GameData.missions
	_acts = GameData.acts
	_add_backdrop()
	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 28)
	root.add_theme_constant_override("margin_top", 22)
	root.add_theme_constant_override("margin_right", 28)
	root.add_theme_constant_override("margin_bottom", 22)
	add_child(root)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	root.add_child(column)
	column.add_child(_build_header())
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	column.add_child(body)
	body.add_child(_build_left())
	body.add_child(_build_right())
	_show_act(0)

func _add_backdrop() -> void:
	var bg := Style.texture("res://generated/assets/scenes/fogon.jpg", true)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.55, 0.5, 0.5)
	add_child(bg)
	var dim := ColorRect.new()
	dim.color = Color(Style.BG, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

func _build_header() -> Control:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	var back := Style.button("← Menú", "wood", 18)
	back.pressed.connect(func() -> void: Navigator.go("main_menu"))
	header.add_child(back)
	header.add_child(Style.title("La campaña", 34))
	var grow := Style.spacer(true)
	header.add_child(grow)
	var subtitle := Style.label("Quince misiones, de 1520 a 1916", 20, Style.MUTED, "italic")
	subtitle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(subtitle)
	return header

func _build_left() -> Control:
	var panel := Style.panel(Color(Style.BG_SOFT, 0.9))
	panel.custom_minimum_size.x = 452
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var tabs := GridContainer.new()
	tabs.columns = 2
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 8)
	box.add_child(tabs)
	for i in _acts.size():
		var tab := Style.button(GameData.act_name(_acts[i]), "wood", 16)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(func() -> void: _show_act(i))
		tabs.add_child(tab)
		_act_buttons.append(tab)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_box)
	return panel

func _build_right() -> Control:
	var panel := Style.panel(Color(Style.BG_SOFT, 0.92))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_detail_box = VBoxContainer.new()
	_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_detail_box)
	return panel

func _show_act(act_index: int) -> void:
	_act = act_index
	for i in _act_buttons.size():
		var button := _act_buttons[i]
		button.add_theme_color_override("font_color", Style.GOLD if i == act_index else Style.CREAM)
	for child in _list_box.get_children():
		child.queue_free()
	var first := -1
	for i in _missions.size():
		if int(_missions[i].get("act", 0)) == act_index:
			if first < 0:
				first = i
			_list_box.add_child(_make_card(i))
	if first >= 0 and (int(_missions[_selected].get("act", 0)) != act_index):
		_selected = first
	elif first >= 0 and _missions.is_empty():
		_selected = first
	_refresh_cards()
	_show_detail()

func _make_card(index: int) -> Button:
	var mission: Dictionary = _missions[index]
	var button := Button.new()
	button.custom_minimum_size.y = 86
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(func() -> void: _select(index))
	var content := HBoxContainer.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 10
	content.offset_right = -10
	content.offset_top = 8
	content.offset_bottom = -8
	content.add_theme_constant_override("separation", 12)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(content)
	var thumb := Style.texture("res://generated/assets/scenes/%s.jpg" % str(mission.get("id", "")), true)
	thumb.custom_minimum_size = Vector2(112, 0)
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(thumb)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(texts)
	var title_text := str(mission.get("title", ""))
	if Progress.is_won(str(mission.get("id", ""))):
		title_text = "✔ " + title_text
	var title := Style.label(title_text, 21, Style.CREAM, "bold")
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.clip_text = true
	texts.add_child(title)
	var year := Style.label("%s · %s" % [str(mission.get("year", "")), str(mission.get("figure", ""))], 15, Style.MUTED, "italic")
	year.mouse_filter = Control.MOUSE_FILTER_IGNORE
	year.clip_text = true
	texts.add_child(year)
	_style_card(button, index)
	return button

func _style_card(button: Button, index: int) -> void:
	var selected := index == _selected
	var normal := Style.box(Style.RED if selected else Color(Style.WOOD, 0.82), Style.GOLD if selected else Color("8f8778"), 2, 6, 8, 8)
	var hover := Style.box(Style.RED_HOVER if selected else Style.WOOD_HOVER, Style.GOLD, 2, 6, 8, 8)
	var pressed := Style.box(Style.RED_DARK, Style.GOLD, 2, 6, 8, 8)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _refresh_cards() -> void:
	var cards := _list_box.get_children()
	for i in cards.size():
		var card := cards[i] as Button
		var mission_index := _mission_index_from_card(i)
		if mission_index >= 0:
			_style_card(card, mission_index)

func _mission_index_from_card(card_pos: int) -> int:
	var seen := -1
	for i in _missions.size():
		if int(_missions[i].get("act", 0)) == _act:
			seen += 1
			if seen == card_pos:
				return i
	return -1

func _select(index: int) -> void:
	_selected = index
	_refresh_cards()
	_show_detail()

func _show_detail() -> void:
	for child in _detail_box.get_children():
		child.queue_free()
	if _missions.is_empty():
		return
	var mission: Dictionary = _missions[_selected]
	var id := str(mission.get("id", ""))
	_detail_box.add_child(Style.title(str(mission.get("title", "")), 38))
	_detail_box.add_child(Style.label("%s  ·  %s" % [str(mission.get("date", "")), str(mission.get("year", ""))], 19, Style.GOLD, "italic"))
	_detail_box.add_child(Style.label("%s — %s" % [str(mission.get("figure", "")), str(mission.get("place", ""))], 20, Style.CREAM, "bold"))
	var picture := Style.texture("res://generated/assets/scenes/%s.jpg" % id, true)
	picture.custom_minimum_size.y = 220
	picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_box.add_child(picture)
	_detail_box.add_child(Style.wrapped(str(mission.get("summary", "")), 19, Style.CREAM, "regular"))
	var play_text := str(mission.get("play", ""))
	if play_text != "":
		_detail_box.add_child(Style.wrapped(play_text, 18, Style.MUTED, "italic"))
	var cast: Array = mission.get("characters", [])
	if not cast.is_empty():
		var cast_row := HFlowContainer.new()
		cast_row.add_theme_constant_override("h_separation", 10)
		cast_row.add_theme_constant_override("v_separation", 6)
		_detail_box.add_child(cast_row)
		for entry in cast:
			if not (entry is Array) or entry.is_empty():
				continue
			var key := str(entry[0])
			var person: Dictionary = GameData.persona(key)
			cast_row.add_child(_make_cast_chip(key, str(person.get("name", key))))
	var objective_box := HBoxContainer.new()
	objective_box.add_theme_constant_override("separation", 8)
	var objective_title := Style.label("Objetivo:", 20, Style.GOLD, "bold")
	objective_box.add_child(objective_title)
	var objective_text := Style.wrapped("Destruí el campamento enemigo y protegé el tuyo.", 20, Style.CREAM, "regular")
	objective_box.add_child(objective_text)
	_detail_box.add_child(objective_box)
	if Progress.is_won(id):
		_detail_box.add_child(Style.label("✔ Misión completada", 20, Style.GOOD, "bold"))
	_detail_box.add_child(Style.label("Escenario nativo con los textos y las fechas de la misión original.", 15, Color(Style.MUTED, 0.8), "italic"))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	var play_button := Style.button("Jugar de nuevo" if Progress.is_won(id) else "Jugar", "red", 24)
	play_button.custom_minimum_size = Vector2(220, 54)
	var index := _selected
	play_button.pressed.connect(func() -> void: _play_mission(index))
	actions.add_child(play_button)
	var codex_button := Style.button("Ver personajes en el códice", "wood", 18)
	codex_button.pressed.connect(func() -> void: Navigator.go("codex", {"back": "campaign"}))
	actions.add_child(codex_button)
	_detail_box.add_child(actions)

func _play_mission(index: int) -> void:
	var scenario := Scenarios.campaign_mission(index)
	if scenario.intro_lines.is_empty():
		Navigator.go("battle", {"scenario": scenario})
	else:
		Audio.stop_music()
		Navigator.go("story", {"scenario": scenario})

func _make_cast_chip(key: String, display_name: String) -> Control:
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", Style.box(Color(Style.WOOD_DARK, 0.75), Color("7a6a58"), 1, 20, 10, 4))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	chip.add_child(row)
	if GameData.portraits.has(key):
		var info: Dictionary = GameData.portraits[key]
		var face := TextureRect.new()
		face.texture = Style.portrait(int(info.get("sheet", 0)), int(info.get("col", 0)), int(info.get("row", 0)))
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		face.custom_minimum_size = Vector2(34, 34)
		row.add_child(face)
	row.add_child(Style.label(display_name, 17, Style.CREAM, "regular"))
	return chip
