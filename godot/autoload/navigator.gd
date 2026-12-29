extends Node

signal screen_requested(screen: String, args: Dictionary)

func go(screen: String, args: Dictionary = {}) -> void:
	screen_requested.emit(screen, args)
