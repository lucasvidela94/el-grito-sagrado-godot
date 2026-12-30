extends Control

var scenario: Scenario = Scenario.new()
var _lines: Array[Dictionary] = []
var _index := 0
var _backdrop: TextureRect
var _veil: TextureRect
var _portrait_frame: PanelContainer
var _portrait: TextureRect
var _speaker: Label
var _text: Label
var _counter: Label
var _next_button: Button
var _dots: HBoxContainer

func build(args: Dictionary) -> void:
	var scenario_arg: Variant = args.get("scenario")
	if scenario_arg is Scenario:
		scenario = scenario_arg
	_lines = scenario.intro_lines
	if _lines.is_empty():
		_go_battle()
		return
	Audio.play_music(scenario.music)
	_build_backdrop()
	_build_header()
	_build_panel()
	_show_line(0)

func _build_backdrop() -> void:
	_backdrop = Style.texture("res://generated/assets/scenes/fogon.jpg", true)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.01, 0.25)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.04, 0.02, 0.01, 0.0), Color(0.04, 0.02, 0.01, 0.55), Color(0.04, 0.02, 0.01, 0.96)])
	var gradient_tex := GradientTexture2D.new()
	gradient_tex.gradient = gradient
	gradient_tex.fill_from = Vector2(0.5, 0.0)
	gradient_tex.fill_to = Vector2(0.5, 1.0)
	gradient_tex.width = 8
	gradient_tex.height = 256
	_veil = TextureRect.new()
	_veil.texture = gradient_tex
	_veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_veil.stretch_mode = TextureRect.STRETCH_SCALE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)

func _build_header() -> void:
	var header := HBoxContainer.new()
	header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header.offset_left = 34
	header.offset_right = -34
	header.offset_top = 22
	header.offset_bottom = 78
	header.add_theme_constant_override("separation", 16)
	add_child(header)
	var back := Style.button("← Campaña", "wood", 18)
	back.pressed.connect(_go_campaign)
	header.add_child(back)
	var title := Style.title(scenario.title, 32)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(title)
	var date := Style.label("%s  ·  %s" % [scenario.year, scenario.subtitle], 19, Style.GOLD, "italic")
	date.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(date)
	header.add_child(Style.spacer(true))
	var skip := Style.button("Saltar historia", "ghost", 18)
	skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	skip.pressed.connect(_go_battle)
	header.add_child(skip)

func _build_panel() -> void:
	var bottom := MarginContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -300
	bottom.offset_bottom = -26
	bottom.add_theme_constant_override("margin_left", 40)
	bottom.add_theme_constant_override("margin_right", 40)
	add_child(bottom)
	var panel := Style.panel(Color(0.08, 0.04, 0.025, 0.9), Style.GOLD)
	bottom.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	_portrait_frame = PanelContainer.new()
	_portrait_frame.add_theme_stylebox_override("panel", Style.box(Style.PARCHMENT, Style.GOLD, 3, 8, 4, 4))
	_portrait_frame.custom_minimum_size = Vector2(132, 132)
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_portrait_frame)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_frame.add_child(_portrait)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_theme_constant_override("separation", 6)
	row.add_child(texts)
	_speaker = Style.label("", 24, Style.GOLD, "bold")
	texts.add_child(_speaker)
	_text = Style.wrapped("", 24, Style.CREAM, "italic")
	texts.add_child(_text)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 14)
	column.add_child(controls)
	_dots = HBoxContainer.new()
	_dots.add_theme_constant_override("separation", 6)
	_dots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	controls.add_child(_dots)
	for i in _lines.size():
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(22, 5)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_dots.add_child(dot)
	controls.add_child(Style.spacer(true))
	_counter = Style.label("", 18, Style.MUTED, "regular")
	_counter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	controls.add_child(_counter)
	_next_button = Style.button("Seguir", "red", 22)
	_next_button.custom_minimum_size = Vector2(200, 48)
	_next_button.pressed.connect(_advance)
	controls.add_child(_next_button)

func _image_path(line: Dictionary) -> String:
	var image := str(line.get("image", ""))
	if image != "":
		var path := "res://generated/assets/scenes/%s.jpg" % image
		if ResourceLoader.exists(path):
			return path
	var fallback := "res://generated/assets/scenes/%s.jpg" % scenario.id
	if ResourceLoader.exists(fallback):
		return fallback
	return "res://generated/assets/scenes/fogon.jpg"

func _show_line(index: int) -> void:
	Audio.stop_voice(self)
	_index = clampi(index, 0, _lines.size() - 1)
	var line: Dictionary = _lines[_index]
	_backdrop.texture = load(_image_path(line))
	var speaker_key := str(line.get("speaker", ""))
	_speaker.text = str(line.get("name", "Narradora"))
	_text.text = "\"%s\"" % str(line.get("text", ""))
	var has_portrait := GameData.portraits.has(speaker_key) and speaker_key != "narradora"
	_portrait_frame.visible = has_portrait
	if has_portrait:
		var info: Dictionary = GameData.portraits[speaker_key]
		_portrait.texture = Style.portrait(int(info.get("sheet", 0)), int(info.get("col", 0)), int(info.get("row", 0)))
	_counter.text = "%d / %d" % [_index + 1, _lines.size()]
	_next_button.text = "A jugar" if _index == _lines.size() - 1 else "Seguir"
	for i in _dots.get_child_count():
		var dot := _dots.get_child(i) as ColorRect
		dot.color = Style.GOLD if i == _index else Color(0.55, 0.45, 0.35, 0.55)
	var voice := str(line.get("voice", ""))
	if voice != "" and GameData.clips.has(scenario.id) and GameData.clips[scenario.id].has(voice):
		Audio.play_voice(scenario.id, voice, 0.95, self)

func _advance() -> void:
	if Navigator.busy:
		return
	if _index >= _lines.size() - 1:
		_go_battle()
	else:
		_show_line(_index + 1)

func _go_battle() -> void:
	if Navigator.busy:
		return
	Audio.stop_voice(self)
	Audio.sfx("objetivo", 0.5)
	Navigator.go("battle", {"scenario": scenario, "auto_start": true})

func _go_campaign() -> void:
	if Navigator.busy:
		return
	Audio.stop_voice(self)
	Navigator.go("campaign")

func _exit_tree() -> void:
	Audio.stop_voice(self)

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_SPACE or key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		_advance()
	elif key.keycode == KEY_ESCAPE:
		_go_campaign()
