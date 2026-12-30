class_name Scenario
extends RefCounted

class Side extends RefCounted:
	var display_name := ""
	var color := Color.WHITE
	var resources: Dictionary = {}
	var units: Array[String] = []
	var buildings: Array[String] = []
	var build: Array[String] = []
	var trains: Dictionary = {}
	var wave_interval := 40.0
	var wave_size := 2
	var wave_growth := 0
	var wave_units: Array[String] = []

var id := "skirmish"
var index := -1
var title := ""
var subtitle := ""
var year := ""
var date := ""
var place := ""
var brief := ""
var play := ""
var objective := ""
var music := "calma"
var biome := "pampa"
var seed_value := 1
var map_size := 76
var victory_text := ""
var defeat_text := ""
var intro_lines: Array[Dictionary] = []
var difficulty := 0
var difficulty_name := ""
var mode := "destroy"
var duration := 0.0
var exit_cell := Vector2i(-1, -1)
var script_id := ""
var player := Side.new()
var enemy := Side.new()

func is_campaign() -> bool:
	return index >= 0

func intro_texts() -> Array[String]:
	var out: Array[String] = []
	for entry in intro_lines:
		out.append(str(entry.get("text", "")))
	return out

func is_survival() -> bool:
	return mode == "survive"
