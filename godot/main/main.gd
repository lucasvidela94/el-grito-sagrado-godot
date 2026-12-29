extends Node

const SCREENS := {
	"main_menu": "res://screens/main_menu/main_menu.gd",
	"campaign": "res://screens/campaign/campaign.gd",
	"codex": "res://screens/codex/codex.gd",
	"options": "res://screens/options/options.gd",
	"credits": "res://screens/credits/credits.gd",
	"battle": "res://screens/battle/battle.gd",
}

var screen: Control = null
var _fade: ColorRect
var _busy := false
var _dev: Dictionary = {}

func _ready() -> void:
	_parse_dev_args()
	Navigator.screen_requested.connect(_on_screen_requested)
	_build_fade()
	if _dev.has("goto"):
		_open_dev_screen()
	else:
		_swap("main_menu", {})
	if _dev.has("shot"):
		_run_dev_shot()

func _parse_dev_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--goto="):
			_dev["goto"] = arg.trim_prefix("--goto=")
		elif arg.begins_with("--shot="):
			_dev["shot"] = arg.trim_prefix("--shot=")
		elif arg.begins_with("--wait="):
			_dev["wait"] = float(arg.trim_prefix("--wait="))
		elif arg == "--demo":
			_dev["demo"] = true
		elif arg == "--briefing":
			_dev["briefing"] = true

func _build_fade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(Style.BG, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)

func _open_dev_screen() -> void:
	var auto_start := not _dev.has("briefing")
	var demo := _dev.has("demo")
	match str(_dev.get("goto", "")):
		"battle":
			_swap("battle", {"scenario": Scenarios.campaign_mission(0), "auto_start": auto_start, "demo": demo})
		"skirmish":
			_swap("battle", {"scenario": Scenarios.skirmish(1), "auto_start": auto_start, "demo": demo})
		_:
			_swap(str(_dev.get("goto", "main_menu")), {})

func _run_dev_shot() -> void:
	var wait := float(_dev.get("wait", 2.0))
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(str(_dev.get("shot", "user://shot.png")))
	get_tree().quit()

func _on_screen_requested(screen_name: String, args: Dictionary) -> void:
	if _busy:
		return
	_busy = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var out := create_tween()
	out.tween_property(_fade, "color:a", 1.0, 0.14)
	await out.finished
	_swap(screen_name, args)
	var back := create_tween()
	back.tween_property(_fade, "color:a", 0.0, 0.2)
	await back.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false

func _swap(screen_name: String, args: Dictionary) -> void:
	if screen:
		screen.queue_free()
		screen = null
	if not SCREENS.has(screen_name):
		push_error("Unknown screen: " + screen_name)
		return
	var node := Control.new()
	node.name = screen_name.to_pascal_case()
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.set_script(load(SCREENS[screen_name]))
	add_child(node)
	screen = node
	if node.has_method("build"):
		node.call("build", args)
