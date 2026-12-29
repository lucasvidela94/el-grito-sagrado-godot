class_name SheetAnim
extends RefCounted

const ROWS5 := [[3, 0], [2, 0], [1, 0], [0, 0], [1, 1], [2, 1], [3, 1], [4, 0]]
const G25 := 0.4363323129985824

var ficha: Dictionary = {}
var atlas: AtlasTexture
var sprite: Sprite2D
var anim_name := ""
var time := 0.0
var frame_index := 0
var row := 0
var flip := false
var done := false
var speed := 1.0
var anchor_y := 0.0

func _init(target: Sprite2D, type_key: String, team_color: Variant = null) -> void:
	sprite = target
	sprite.centered = true
	ficha = GameData.fichas.get(type_key, {})
	atlas = AtlasTexture.new()
	var atlas_path := "res://generated/assets/sprites/%s.webp" % type_key
	if ResourceLoader.exists(atlas_path):
		atlas.atlas = load(atlas_path)
	sprite.texture = atlas
	if team_color != null and bool(ficha.get("team", false)):
		var mask_path := "res://generated/assets/sprites/%s_mask.webp" % type_key
		if ResourceLoader.exists(mask_path):
			var material := ShaderMaterial.new()
			material.shader = load("res://shaders/team_tint.gdshader")
			material.set_shader_parameter("mask_texture", load(mask_path))
			material.set_shader_parameter("team_color", team_color)
			sprite.material = material
	var anims: Dictionary = ficha.get("anims", {})
	if anims.has("idle"):
		anim_name = "idle"
	elif not anims.is_empty():
		anim_name = str(anims.keys()[0])
	if anim_name != "":
		_apply_frame(anims[anim_name], 0)

func has_anim(name: String) -> bool:
	return ficha.get("anims", {}).has(name)

func set_anim(name: String, restart: bool = false) -> void:
	if not has_anim(name):
		return
	if name == anim_name and not restart:
		return
	anim_name = name
	time = 0.0
	frame_index = 0
	done = false
	var anim: Dictionary = ficha.get("anims", {}).get(anim_name, {})
	if not anim.is_empty():
		_apply_frame(anim, 0)

func set_static(name: String, offset: int = 0) -> void:
	if not has_anim(name):
		return
	anim_name = name
	time = 0.0
	done = false
	var anim: Dictionary = ficha.get("anims", {}).get(anim_name, {})
	var count := maxi(1, int(anim.get("n", 1)))
	_apply_frame(anim, posmod(offset, count))

func heading_row(heading: float) -> Array:
	var anim: Dictionary = ficha.get("anims", {}).get(anim_name, {})
	var dirs := int(anim.get("dirs", 1))
	if dirs == 1:
		return [0, false]
	var m := 8 if dirs == 9 else 4
	var r := fposmod(heading - G25 + PI, TAU) - PI
	var c := r / PI * m
	var k := int(round(c))
	if k > m:
		k -= m * 2
	if k <= -m:
		k += m * 2
	if dirs == 9:
		return [absi(k), k > 0 and k < 8]
	var idx := k + 3
	if idx < 0 or idx >= ROWS5.size():
		return [0, false]
	return ROWS5[idx]

func advance(delta: float, heading: float) -> void:
	var anim: Dictionary = ficha.get("anims", {}).get(anim_name, {})
	if anim.is_empty():
		return
	time += delta * speed
	var count := maxi(1, int(anim.get("n", 1)))
	var fps := float(anim.get("fps", 1))
	var raw := int(time * fps)
	if bool(anim.get("loop", false)):
		frame_index = raw % count
		done = false
	else:
		frame_index = mini(raw, count - 1)
		done = raw >= count - 1
	var hr: Array = heading_row(heading)
	row = int(hr[0])
	flip = bool(hr[1])
	_apply_frame(anim, frame_index)

func _apply_frame(anim: Dictionary, index: int) -> void:
	var frames: Array = anim.get("f", [])
	if frames.is_empty():
		return
	var count := maxi(1, int(anim.get("n", 1)))
	var pick := row * count + index
	if pick < 0 or pick >= frames.size():
		pick = 0
	var f: Array = frames[pick]
	var x := float(f[0])
	var y := float(f[1])
	var w := float(f[2])
	var h := float(f[3])
	var ox := float(f[4])
	var oy := float(f[5])
	anchor_y = oy
	atlas.region = Rect2(x, y, w, h)
	sprite.flip_h = flip
	if flip:
		sprite.offset = Vector2(ox - w * 0.5, h * 0.5 - oy)
	else:
		sprite.offset = Vector2(w * 0.5 - ox, h * 0.5 - oy)

static func still_frame(type_key: String) -> Dictionary:
	var info: Dictionary = GameData.fichas.get(type_key, {})
	var anims: Dictionary = info.get("anims", {})
	if anims.is_empty():
		return {"texture": null, "offset": Vector2.ZERO}
	var anim: Dictionary = anims.get("idle", anims.values()[0])
	var frames: Array = anim.get("f", [])
	if frames.is_empty():
		return {"texture": null, "offset": Vector2.ZERO}
	var frame: Array = frames[0]
	var atlas := AtlasTexture.new()
	var atlas_path := "res://generated/assets/sprites/%s.webp" % type_key
	if ResourceLoader.exists(atlas_path):
		atlas.atlas = load(atlas_path)
	var w := float(frame[2])
	var h := float(frame[3])
	var ox := float(frame[4])
	var oy := float(frame[5])
	atlas.region = Rect2(float(frame[0]), float(frame[1]), w, h)
	return {"texture": atlas, "offset": Vector2(w * 0.5 - ox, h * 0.5 - oy)}
