class_name Terrain
extends Node2D

const GROUND_NAMES := ["pasto", "seco", "arena", "tierra", "roca", "nieve", "calle", "barro", "acantilado", "hojarasca", "pasto2", "pedregullo"]
const EX := Vector2(Iso.C25, -Iso.S25 * Iso.SE40) * Iso.PPU
const EZ := Vector2(-Iso.S25, -Iso.C25 * Iso.SE40) * Iso.PPU

var width := 0
var height := 0
var kinds := PackedByteArray()
var textures: Array[Texture2D] = []

static func create(map_width: int, map_height: int, seed_value: int, biome: String) -> Terrain:
	var terrain := Terrain.new()
	terrain.width = map_width
	terrain.height = map_height
	terrain.z_index = -10
	terrain._load_textures()
	terrain._paint(seed_value, biome)
	return terrain

func _load_textures() -> void:
	for ground_name in GROUND_NAMES:
		var tex: Texture2D = load("res://generated/assets/ground/%s.webp" % ground_name)
		var image := tex.get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		image.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		textures.append(ImageTexture.create_from_image(image))

func _paint(seed_value: int, biome: String) -> void:
	kinds.resize(width * height)
	var noise_a := FastNoiseLite.new()
	noise_a.seed = seed_value
	noise_a.frequency = 0.055
	noise_a.fractal_octaves = 3
	var noise_b := FastNoiseLite.new()
	noise_b.seed = seed_value + 91
	noise_b.frequency = 0.12
	noise_b.fractal_octaves = 2
	for z in height:
		for x in width:
			var a := noise_a.get_noise_2d(float(x), float(z)) * 0.5 + 0.5
			var b := noise_b.get_noise_2d(float(x), float(z)) * 0.5 + 0.5
			kinds[z * width + x] = _kind_for(biome, a, b)
	queue_redraw()

func _kind_for(biome: String, a: float, b: float) -> int:
	match biome:
		"patagonia":
			if a > 0.74:
				return 11 if b > 0.5 else 1
			if a < 0.3:
				return 2
			if b > 0.66:
				return 11
			if b < 0.3:
				return 0
			return 1
		"andes":
			if a < 0.24:
				return 5
			if a > 0.68:
				return 0 if b > 0.5 else 10
			if b > 0.7:
				return 9
			if b < 0.26:
				return 11
			return 4
		"litoral":
			if a < 0.24:
				return 7
			if a < 0.34:
				return 2
			if b > 0.68:
				return 10
			if b < 0.3:
				return 3
			return 0
		_:
			if a > 0.74:
				return 10
			if a < 0.26:
				return 3
			if b > 0.72:
				return 1
			if b < 0.25:
				return 10
			return 0

func _draw() -> void:
	var axis_x := EX / 64.0
	var axis_y := EZ / 64.0
	for z in height:
		for x in width:
			var kind := int(kinds[z * width + x])
			draw_set_transform_matrix(Transform2D(axis_x, axis_y, Iso.project(float(x), float(z))))
			draw_texture_rect(textures[kind], Rect2(0.0, 0.0, 64.0, 64.0), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)
