class_name Style
extends RefCounted

const BG := Color("170b07")
const BG_SOFT := Color("2a130c")
const INK := Color("33190e")
const CREAM := Color("f0e4c8")
const PARCHMENT := Color("ecdcb4")
const GOLD := Color("c9a65a")
const RED := Color("8c1c1a")
const RED_HOVER := Color("a82a24")
const RED_DARK := Color("6f1413")
const WOOD := Color("4b2a17")
const WOOD_HOVER := Color("6a3c20")
const WOOD_DARK := Color("2a130c")
const GREEN := Color("2f6b3a")
const GREEN_HOVER := Color("3b8449")
const GREEN_DARK := Color("24542e")
const BORDER_SOFT := Color("8f8778")
const MUTED := Color("b8a888")
const GOOD := Color("8fd18a")
const BAD := Color("e47a6a")
const RING := Color("b6f0a0")
const PLAYER_COLOR := Color("4aa3df")
const ENEMY_COLOR := Color("c02a2a")

const BUTTON_VARIATIONS := {
	"red": &"ButtonRed",
	"wood": &"ButtonWood",
	"ghost": &"ButtonGhost",
	"green": &"ButtonGreen",
}

const FONT_FILES := {
	"regular": "alegreya-latin-400-normal.woff2",
	"italic": "alegreya-latin-400-italic.woff2",
	"bold": "alegreya-latin-700-normal.woff2",
	"title": "alegreya-sc-latin-700-normal.woff2",
	"sans": "alegreya-sans-latin-400-normal.woff2",
	"sans_bold": "alegreya-sans-latin-700-normal.woff2",
}

static var _fonts: Dictionary = {}

static func font(kind: String = "regular") -> Font:
	if not _fonts.has(kind):
		var file: String = FONT_FILES.get(kind, FONT_FILES["regular"])
		_fonts[kind] = load("res://ui/fonts/" + file)
	return _fonts[kind]

static func box(bg: Color, border: Color = GOLD, width: int = 2, radius: int = 6, pad_x: int = 16, pad_y: int = 9) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	return sb

static func flat_box(bg: Color, border: Color, width: int = 2, radius: int = 6, pad_x: int = 16, pad_y: int = 9) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb

static func panel(bg: Color = Color(BG_SOFT, 0.94), border: Color = GOLD) -> PanelContainer:
	var panel_node := PanelContainer.new()
	if bg != Color(BG_SOFT, 0.94) or border != GOLD:
		panel_node.add_theme_stylebox_override("panel", box(bg, border, 2, 8, 16, 14))
	return panel_node

static func button(text: String, kind: String = "wood", size: int = 22) -> Button:
	var button_node := Button.new()
	button_node.text = text
	button_node.theme_type_variation = BUTTON_VARIATIONS.get(kind, &"ButtonWood")
	button_node.focus_mode = Control.FOCUS_ALL
	button_node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if size != 22:
		button_node.add_theme_font_size_override("font_size", size)
	button_node.mouse_entered.connect(func() -> void:
		if not button_node.disabled:
			Audio.sfx("clic", 0.5)
	)
	return button_node

static func label(text: String, size: int = 20, color: Color = CREAM, kind: String = "regular", align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label_node := Label.new()
	label_node.text = text
	label_node.add_theme_font_override("font", font(kind))
	label_node.add_theme_font_size_override("font_size", size)
	if color != CREAM:
		label_node.add_theme_color_override("font_color", color)
	label_node.horizontal_alignment = align
	return label_node

static func title(text: String, size: int = 38, color: Color = CREAM, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label_node := label(text, size, color, "title", align)
	label_node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	label_node.add_theme_constant_override("shadow_offset_x", 2)
	label_node.add_theme_constant_override("shadow_offset_y", 3)
	return label_node

static func wrapped(text: String, size: int = 20, color: Color = CREAM, kind: String = "regular", width: float = 0.0) -> Label:
	var label_node := label(text, size, color, kind)
	label_node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if width > 0.0:
		label_node.custom_minimum_size.x = width
	return label_node

static func margin(child: Control, left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var box_node := MarginContainer.new()
	box_node.add_theme_constant_override("margin_left", left)
	box_node.add_theme_constant_override("margin_top", top)
	box_node.add_theme_constant_override("margin_right", right)
	box_node.add_theme_constant_override("margin_bottom", bottom)
	box_node.add_child(child)
	return box_node

static func spacer(expand: bool = true, min_size: Vector2 = Vector2.ZERO) -> Control:
	var spacer_node := Control.new()
	spacer_node.custom_minimum_size = min_size
	spacer_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if expand:
		spacer_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spacer_node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return spacer_node

static func texture(path: String, cover: bool = false, expand: bool = true) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = load(path)
	if expand:
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return rect

static func cost_text(cost: Dictionary) -> String:
	var names: Dictionary = GameData.resources
	var parts: Array[String] = []
	for key in ["c", "m", "p", "l"]:
		if cost.has(key):
			parts.append("%d %s" % [int(cost[key]), str(names.get(key, key)).to_lower()])
	return ", ".join(parts)

static func portrait(sheet: int, col: int, row: int) -> AtlasTexture:
	var tex := AtlasTexture.new()
	var atlas: Texture2D = load("res://generated/assets/portraits/%d.jpg" % sheet)
	tex.atlas = atlas
	var size := Vector2(atlas.get_width() / 3.0, atlas.get_height() / 2.0)
	tex.region = Rect2(col * size.x, row * size.y, size.x, size.y)
	return tex
