extends Node

const CONFIG_PATH := "user://progress.cfg"

var won: Dictionary = {}
var persistence_enabled := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_progress()

func _load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	var stored: Variant = cfg.get_value("campaign", "won", {})
	if stored is Dictionary:
		won = stored

func is_won(id: String) -> bool:
	return bool(won.get(id, false))

func mark_won(id: String) -> void:
	if id == "" or id == "skirmish" or is_won(id):
		return
	won[id] = true
	save_progress()

func save_progress() -> void:
	if not persistence_enabled:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("campaign", "won", won)
	cfg.save(CONFIG_PATH)
