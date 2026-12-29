extends Node

func _ready() -> void:
	var theme := Theme.new()
	theme.default_font = Style.font("regular")
	theme.default_font_size = 20
	theme.set_color("font_color", "Label", Style.CREAM)

	theme.set_stylebox("panel", "PanelContainer", Style.box(Color(Style.BG_SOFT, 0.94), Style.GOLD, 2, 8, 16, 14))

	_register_button(theme, "Button", Style.WOOD, Style.WOOD_HOVER, Style.WOOD_DARK, Style.BORDER_SOFT)
	_register_variation(theme, "ButtonWood", Style.WOOD, Style.WOOD_HOVER, Style.WOOD_DARK, Style.BORDER_SOFT)
	_register_variation(theme, "ButtonRed", Style.RED, Style.RED_HOVER, Style.RED_DARK, Color("e6d8b8"))
	_register_variation(theme, "ButtonGhost", Color(Style.WOOD_DARK, 0.55), Color(Style.WOOD_HOVER, 0.9), Style.WOOD_DARK, Color("7a6a58"))
	_register_variation(theme, "ButtonGreen", Style.GREEN, Style.GREEN_HOVER, Style.GREEN_DARK, Color("cfc4a4"))

	theme.set_stylebox("slider", "HSlider", Style.flat_box(Color(Style.WOOD_DARK, 0.9), Color("5a4636"), 1, 4, 0, 3))
	theme.set_stylebox("grabber_area", "HSlider", Style.flat_box(Style.GOLD, Style.GOLD, 0, 4, 0, 3))
	theme.set_stylebox("grabber_area_highlight", "HSlider", Style.flat_box(Style.CREAM, Style.CREAM, 0, 4, 0, 3))

	theme.set_font("font", "CheckButton", Style.font("regular"))
	theme.set_font_size("font_size", "CheckButton", 20)
	theme.set_color("font_color", "CheckButton", Style.CREAM)
	theme.set_color("font_pressed_color", "CheckButton", Style.CREAM)
	theme.set_color("font_hover_color", "CheckButton", Style.CREAM)
	theme.set_color("font_hover_pressed_color", "CheckButton", Style.CREAM)
	theme.set_color("font_focus_color", "CheckButton", Style.CREAM)

	theme.set_stylebox("scroll", "VScrollBar", Style.flat_box(Color(Style.WOOD_DARK, 0.4), Color(0, 0, 0, 0), 0, 4, 2, 2))
	theme.set_stylebox("grabber", "VScrollBar", Style.flat_box(Color(Style.GOLD, 0.6), Color(Style.GOLD, 0.6), 0, 4, 2, 2))
	theme.set_stylebox("grabber_highlight", "VScrollBar", Style.flat_box(Style.GOLD, Style.GOLD, 0, 4, 2, 2))
	theme.set_stylebox("grabber_pressed", "VScrollBar", Style.flat_box(Style.CREAM, Style.CREAM, 0, 4, 2, 2))

	var error := ResourceSaver.save(theme, "res://ui/theme.tres")
	print("theme saved: ", error == OK)
	get_tree().quit(0 if error == OK else 1)

func _register_variation(theme: Theme, name: String, normal: Color, hover: Color, pressed: Color, border: Color) -> void:
	theme.set_type_variation(name, "Button")
	_register_button(theme, name, normal, hover, pressed, border)

func _register_button(theme: Theme, type_name: String, normal: Color, hover: Color, pressed: Color, border: Color) -> void:
	theme.set_stylebox("normal", type_name, Style.box(normal, border, 2, 6, 18, 9))
	theme.set_stylebox("hover", type_name, Style.box(hover, Style.GOLD, 2, 6, 18, 9))
	theme.set_stylebox("pressed", type_name, Style.box(pressed, Style.GOLD, 2, 6, 18, 9))
	theme.set_stylebox("focus", type_name, Style.box(hover, Style.GOLD, 2, 6, 18, 9))
	theme.set_stylebox("disabled", type_name, Style.box(Color(Style.WOOD_DARK, 0.72), Color("5a4a3a", 0.85), 2, 6, 18, 9))
	theme.set_font("font", type_name, Style.font("bold"))
	theme.set_font_size("font_size", type_name, 22)
	theme.set_color("font_color", type_name, Style.CREAM)
	theme.set_color("font_hover_color", type_name, Color.WHITE)
	theme.set_color("font_pressed_color", type_name, Style.GOLD)
	theme.set_color("font_focus_color", type_name, Color.WHITE)
	theme.set_color("font_hover_pressed_color", type_name, Color.WHITE)
	theme.set_color("font_disabled_color", type_name, Color("9a8a76"))
