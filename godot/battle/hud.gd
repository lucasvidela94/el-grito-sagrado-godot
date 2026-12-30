class_name Hud
extends CanvasLayer

const RESOURCE_COLORS := {"c": Color("e8b35a"), "m": Color("c99a5b"), "p": Color("cfcfcf"), "l": Color("dfe6ee")}

var battle: BattleScreen
var scenario: Scenario = Scenario.new()
var root: Control
var top_panel: PanelContainer
var bottom_panel: PanelContainer
var modal_layer: Control
var banner: Label
var title_label: Label
var timer_label: Label
var objective_label: Label
var dialogue_panel: PanelContainer
var dialogue_name: Label
var dialogue_text: Label
var dialogue_time := 0.0
var dialogue_queue: Array[Dictionary] = []
var pop_label: Label
var resource_labels: Dictionary = {}
var selection_name: Label
var selection_detail: Label
var selection_hp: Label
var actions_box: HBoxContainer
var minimap: Minimap
var _banner_time := 0.0
var _actions_key := ""
var _actions_timer := 0.0
var _modal_kind := ""

func setup(owner_battle: BattleScreen, scenario_data: Scenario) -> void:
	battle = owner_battle
	scenario = scenario_data
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_top_bar()
	_build_bottom_bar()
	_build_minimap()
	_build_banner()
	_build_objective()
	_build_dialogue()
	modal_layer = Control.new()
	modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(modal_layer)

func _build_top_bar() -> void:
	top_panel = PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", Style.box(Color(Style.BG, 0.94), Color("5a4636"), 0, 0, 16, 6))
	top_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_panel.offset_bottom = 46
	root.add_child(top_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	top_panel.add_child(row)
	var year_text := scenario.year
	title_label = Style.label(scenario.title, 21, Style.GOLD, "bold")
	row.add_child(title_label)
	if year_text != "":
		var year_label := Style.label(year_text, 18, Style.MUTED, "italic")
		year_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(year_label)
	timer_label = Style.label("", 21, Style.GOLD, "bold")
	timer_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	timer_label.visible = false
	row.add_child(timer_label)
	row.add_child(Style.spacer(true))
	for key in ["c", "m", "p", "l"]:
		var chip := Style.label("", 20, RESOURCE_COLORS.get(key, Style.CREAM), "bold")
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.custom_minimum_size.x = 104
		row.add_child(chip)
		resource_labels[key] = chip
	pop_label = Style.label("", 20, Style.CREAM, "bold")
	pop_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pop_label.custom_minimum_size.x = 110
	row.add_child(pop_label)
	var menu_button := Style.button("Menú (Esc)", "ghost", 16)
	menu_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_button.pressed.connect(func() -> void: battle.toggle_pause())
	row.add_child(menu_button)

func _build_bottom_bar() -> void:
	bottom_panel = PanelContainer.new()
	bottom_panel.add_theme_stylebox_override("panel", Style.box(Color(Style.BG, 0.94), Color("5a4636"), 0, 0, 16, 8))
	bottom_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_panel.offset_top = -98
	bottom_panel.offset_bottom = 0
	root.add_child(bottom_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	bottom_panel.add_child(row)
	var info := VBoxContainer.new()
	info.custom_minimum_size.x = 330
	info.add_theme_constant_override("separation", 0)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	selection_name = Style.label("Sin selección", 21, Style.CREAM, "bold")
	selection_name.clip_text = true
	info.add_child(selection_name)
	selection_detail = Style.label("Clic para elegir · clic derecho para ordenar", 15, Style.MUTED, "regular")
	selection_detail.clip_text = true
	info.add_child(selection_detail)
	selection_hp = Style.label("", 15, Style.GOOD, "bold")
	info.add_child(selection_hp)
	row.add_child(Style.spacer(true))
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	row.add_child(scroll)
	actions_box = HBoxContainer.new()
	actions_box.add_theme_constant_override("separation", 8)
	actions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions_box.alignment = BoxContainer.ALIGNMENT_END
	scroll.add_child(actions_box)

func _build_minimap() -> void:
	minimap = Minimap.new()
	minimap.setup(battle)
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.offset_left = -216
	minimap.offset_right = -18
	minimap.offset_top = 58
	minimap.offset_bottom = 214
	root.add_child(minimap)

func _build_banner() -> void:
	banner = Style.title("", 30, Style.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.anchor_left = 0.0
	banner.anchor_right = 1.0
	banner.offset_top = 104
	banner.offset_bottom = 148
	banner.modulate.a = 0.0
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(banner)

func _build_objective() -> void:
	objective_label = Style.label("", 20, Style.CREAM, "italic", HORIZONTAL_ALIGNMENT_CENTER)
	objective_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	objective_label.offset_top = 50
	objective_label.offset_bottom = 78
	objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	objective_label.add_theme_constant_override("shadow_offset_x", 1)
	objective_label.add_theme_constant_override("shadow_offset_y", 2)
	objective_label.visible = false
	root.add_child(objective_label)

func _build_dialogue() -> void:
	dialogue_panel = PanelContainer.new()
	dialogue_panel.add_theme_stylebox_override("panel", Style.box(Color(0.06, 0.03, 0.02, 0.92), Style.GOLD, 2, 8, 18, 10))
	dialogue_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue_panel.offset_left = -360
	dialogue_panel.offset_right = 360
	dialogue_panel.offset_top = -184
	dialogue_panel.offset_bottom = -110
	dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_panel.visible = false
	root.add_child(dialogue_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_panel.add_child(box)
	dialogue_name = Style.label("", 20, Style.GOLD, "bold")
	box.add_child(dialogue_name)
	dialogue_text = Style.wrapped("", 21, Style.CREAM, "italic")
	box.add_child(dialogue_text)

func set_objective(text: String) -> void:
	objective_label.text = text
	objective_label.visible = text != ""

func show_dialogue(speaker: String, text: String, seconds: float = 4.5) -> void:
	if dialogue_panel.visible and dialogue_time > 0.0:
		dialogue_queue.append({"speaker": speaker, "text": text, "seconds": seconds})
		return
	_present_dialogue(speaker, text, seconds)

func _present_dialogue(speaker: String, text: String, seconds: float) -> void:
	dialogue_name.text = speaker
	dialogue_text.text = "«%s»" % text
	dialogue_time = seconds
	dialogue_panel.visible = true

func refresh(delta: float) -> void:
	if dialogue_time > 0.0:
		dialogue_time -= delta
		if dialogue_time <= 0.0 and dialogue_panel != null:
			if not dialogue_queue.is_empty():
				var next: Dictionary = dialogue_queue.pop_front()
				_present_dialogue(str(next["speaker"]), str(next["text"]), float(next["seconds"]))
			else:
				dialogue_panel.visible = false
	var resources: Dictionary = battle.economy.wallet(1)
	for key in resource_labels.keys():
		var res_label: Label = resource_labels[key]
		res_label.text = "%s %d" % [GameData.resource_name(key), int(resources.get(key, 0.0))]
	pop_label.text = "Población %d/%d" % [battle.pop_used(1), battle.pop_cap(1)]
	if battle.mission_script != null and battle.mission_script.timer_label != "":
		timer_label.visible = true
		var script_remaining: int = int(ceil(battle.mission_script.timer_remaining))
		timer_label.text = "%s %d:%02d" % [battle.mission_script.timer_label, script_remaining / 60, script_remaining % 60]
	elif battle.scenario.mode == "survive":
		timer_label.visible = true
		var remaining: int = int(ceil(battle.countdown))
		timer_label.text = "Resistí %d:%02d" % [remaining / 60, remaining % 60]
	elif battle.scenario.mode == "reach":
		timer_label.visible = true
		timer_label.text = "Llegá a la marca"
	else:
		timer_label.visible = false
	_update_selection_text()
	_actions_timer -= delta
	if _actions_timer <= 0.0:
		_actions_timer = 0.2
		_update_actions()
	if _banner_time > 0.0:
		_banner_time -= delta
		banner.modulate.a = clampf(_banner_time / 0.5, 0.0, 1.0)

func _update_selection_text() -> void:
	var units: Array = battle.selected_units
	var building = battle.selected_building
	if building != null and is_instance_valid(building):
		var b := building as Building
		selection_name.text = b.display_name()
		if not b.complete:
			selection_detail.text = "En construcción · %d%%" % int(b.progress * 100.0)
		elif not b.queue.is_empty():
			var first: UnitDef = GameData.unit(b.queue[0])
			selection_detail.text = "Cola: %d · %s (%d%%)" % [b.queue.size(), first.display_name, int(100.0 * b.queue_timer / maxf(1.0, first.train_time))]
		else:
			selection_detail.text = b.def.description
			if selection_detail.text == "":
				selection_detail.text = "Edificio"
		selection_hp.text = "Vida %d / %d" % [int(b.hp), int(b.max_hp)]
	elif units.size() == 1:
		var u: Unit = units[0]
		selection_name.text = u.display_name()
		if u.carry_amount > 0.5:
			selection_detail.text = "Lleva %d %s" % [int(u.carry_amount), GameData.resource_name(u.carry_kind).to_lower()]
		elif u.def.description != "":
			selection_detail.text = u.def.description
		else:
			selection_detail.text = "Unidad"
		selection_hp.text = "Vida %d / %d" % [int(u.hp), int(u.max_hp)]
	elif units.size() > 1:
		selection_name.text = "%d unidades" % units.size()
		var counts := {}
		for u in units:
			var unit: Unit = u
			counts[unit.display_name()] = int(counts.get(unit.display_name(), 0)) + 1
		var parts: Array[String] = []
		for key in counts.keys():
			parts.append("%s ×%d" % [str(key), int(counts[key])])
		selection_detail.text = ", ".join(parts)
		selection_hp.text = ""
	else:
		selection_name.text = "Sin selección"
		selection_detail.text = "Clic para elegir · clic derecho para ordenar"
		selection_hp.text = ""

func _update_actions() -> void:
	var units: Array = battle.selected_units
	var building = battle.selected_building
	var types: Array[String] = []
	var mode := ""
	var queue_sig := ""
	if building != null and is_instance_valid(building):
		var b := building as Building
		if b.team == 1 and b.complete and not b.trains.is_empty():
			mode = "train"
			types = b.trains.duplicate()
			queue_sig = ",".join(b.queue) + str(b.queue.size())
	elif units.size() > 0:
		var has_worker := false
		for u in units:
			if (u as Unit).is_worker:
				has_worker = true
		if has_worker:
			mode = "build"
			for type_key in scenario.player.build:
				if not types.has(type_key):
					types.append(type_key)
	var key_parts: Array[String] = [mode, queue_sig]
	for type_key in types:
		key_parts.append(type_key)
		var cost: Dictionary = GameData.building(type_key).cost if mode == "build" else GameData.unit(type_key).cost
		key_parts.append("1" if battle.can_afford(1, cost) else "0")
		if mode == "train":
			key_parts.append("p1" if battle.has_pop_room(1, type_key) else "p0")
	var key := "|".join(key_parts)
	if key == _actions_key:
		return
	_actions_key = key
	for child in actions_box.get_children():
		child.queue_free()
	if mode == "build":
		for type_key in types:
			var def: BuildingDef = GameData.building(type_key)
			var button := Style.button("%s · %s" % [def.display_name, Style.cost_text(def.cost)], "wood", 15)
			button.disabled = not battle.can_afford(1, def.cost)
			var chosen: String = type_key
			button.pressed.connect(func() -> void: battle.start_placement(chosen))
			actions_box.add_child(button)
	elif mode == "train":
		for type_key in types:
			var def: UnitDef = GameData.unit(type_key)
			var button := Style.button("%s · %s" % [def.display_name, Style.cost_text(def.cost)], "green", 15)
			button.disabled = not battle.can_afford(1, def.cost) or not battle.has_pop_room(1, type_key)
			var chosen_unit: String = type_key
			button.pressed.connect(func() -> void: battle.queue_unit(building, chosen_unit))
			actions_box.add_child(button)

func show_banner(text: String, seconds: float = 2.5) -> void:
	banner.text = text
	_banner_time = seconds
	banner.modulate.a = 1.0

func _clear_modal() -> void:
	for child in modal_layer.get_children():
		child.queue_free()
	modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_kind = ""

func _open_modal() -> VBoxContainer:
	_clear_modal()
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(center)
	var panel := Style.panel()
	panel.custom_minimum_size.x = 760
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	return box

func show_briefing(on_start: Callable) -> void:
	var box := _open_modal()
	_modal_kind = "briefing"
	box.add_child(Style.title(scenario.title, 42))
	var meta_parts: Array[String] = []
	for value in [scenario.year, scenario.date, scenario.subtitle, scenario.place]:
		if value != "" and not meta_parts.has(value):
			meta_parts.append(value)
	if not meta_parts.is_empty():
		box.add_child(Style.label("  ·  ".join(meta_parts), 19, Style.GOLD, "italic"))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 400
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)
	var image_path := "res://generated/assets/scenes/%s.jpg" % scenario.id
	if not ResourceLoader.exists(image_path):
		image_path = "res://generated/assets/scenes/fogon.jpg"
	var picture := Style.texture(image_path, true)
	picture.custom_minimum_size.y = 190
	picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(picture)
	if scenario.brief != "":
		body.add_child(Style.wrapped(scenario.brief, 19, Style.CREAM, "regular"))
	if scenario.play != "":
		body.add_child(Style.wrapped(scenario.play, 18, Style.MUTED, "italic"))
	if not scenario.intro_lines.is_empty():
		body.add_child(Style.label("La historia", 22, Style.GOLD, "bold"))
		for entry in scenario.intro_lines:
			body.add_child(Style.wrapped("%s: %s" % [str(entry.get("name", "")), str(entry.get("text", ""))], 19, Style.CREAM, "italic"))
	var objective_row := HBoxContainer.new()
	objective_row.add_theme_constant_override("separation", 8)
	objective_row.add_child(Style.label("Objetivo:", 20, Style.GOLD, "bold"))
	objective_row.add_child(Style.wrapped(scenario.objective, 20, Style.CREAM, "bold"))
	body.add_child(objective_row)
	if scenario.difficulty_name != "":
		box.add_child(Style.label("Dificultad: %s" % scenario.difficulty_name, 19, Style.MUTED, "italic"))
	var start := Style.button("Comenzar", "red", 24)
	start.custom_minimum_size = Vector2(220, 54)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.pressed.connect(on_start)
	box.add_child(start)

func show_pause(on_resume: Callable, on_menu: Callable) -> void:
	var box := _open_modal()
	_modal_kind = "pause"
	box.add_child(Style.title("Pausa", 40, Style.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	var resume := Style.button("Seguir jugando", "red", 22)
	resume.pressed.connect(on_resume)
	box.add_child(resume)
	var menu := Style.button("Salir al menú", "wood", 20)
	menu.pressed.connect(on_menu)
	box.add_child(menu)

func show_result(win: bool, text: String, stats: Dictionary, primary_label: String, on_primary: Callable, on_menu: Callable) -> void:
	var box := _open_modal()
	_modal_kind = "result"
	box.add_child(Style.title("Victoria" if win else "Derrota", 52, Style.GOLD if win else Style.BAD, HORIZONTAL_ALIGNMENT_CENTER))
	if text != "":
		box.add_child(Style.wrapped(text, 21, Style.CREAM, "italic"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	for entry in stats.get("rows", []):
		grid.add_child(Style.label(str(entry[0]), 19, Style.MUTED, "regular"))
		grid.add_child(Style.label(str(entry[1]), 19, Style.CREAM, "bold"))
	box.add_child(Style.spacer(false, Vector2(0, 6)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var primary := Style.button(primary_label, "red", 22)
	primary.custom_minimum_size = Vector2(230, 52)
	primary.pressed.connect(on_primary)
	row.add_child(primary)
	var menu := Style.button("Menú", "wood", 20)
	menu.custom_minimum_size = Vector2(150, 52)
	menu.pressed.connect(on_menu)
	row.add_child(menu)

func close_modal() -> void:
	_clear_modal()

func is_modal_open() -> bool:
	return _modal_kind != ""
