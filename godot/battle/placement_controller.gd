class_name PlacementController
extends RefCounted

var battle: BattleScreen
var ghost: Sprite2D
var placing := ""
var ghost_cell := Vector2i.ZERO
var ghost_valid := false

func _init(owner_battle: BattleScreen, world_node: Node2D) -> void:
	battle = owner_battle
	ghost = Sprite2D.new()
	ghost.z_index = 60
	ghost.visible = false
	world_node.add_child(ghost)

func active() -> bool:
	return placing != ""

func start(type_key: String) -> void:
	if not battle.running or battle.paused or battle.finished:
		return
	var def: BuildingDef = GameData.building(type_key)
	if not battle.can_afford(1, def.cost):
		Audio.sfx("error", 0.5)
		battle.hud.show_banner("No hay recursos suficientes", 1.6)
		return
	placing = type_key
	var frame: Dictionary = SheetAnim.still_frame(def.sprite_key)
	ghost.texture = frame.get("texture")
	ghost.offset = frame.get("offset", Vector2.ZERO)
	ghost.visible = true
	ghost_cell = Vector2i(int(battle.player_base.x), int(battle.player_base.y))
	ghost_valid = false
	update_ghost()

func cancel() -> void:
	placing = ""
	ghost.visible = false

func update_ghost() -> void:
	if placing == "":
		return
	var def: BuildingDef = GameData.building(placing)
	var footprint := def.size
	var world_u: Vector2 = battle.mouse_world()
	var center := Vector2i(floori(world_u.x), floori(world_u.y))
	ghost_cell = center - Vector2i(footprint / 2, footprint / 2)
	ghost_valid = battle.can_place(ghost_cell, footprint)
	ghost.position = Iso.project(ghost_cell.x + footprint * 0.5, ghost_cell.y + footprint * 0.5)
	ghost.modulate = Color(0.62, 1.0, 0.62, 0.82) if ghost_valid else Color(1.0, 0.42, 0.38, 0.78)

func try_place(keep: bool) -> void:
	if placing == "":
		return
	update_ghost()
	if not ghost_valid:
		Audio.sfx("error", 0.5)
		return
	var type_key := placing
	var def: BuildingDef = GameData.building(type_key)
	if not battle.can_afford(1, def.cost):
		Audio.sfx("error", 0.5)
		cancel()
		return
	battle.pay(1, def.cost)
	var site: Building = battle.create_building(1, type_key, ghost_cell, false)
	Audio.sfx("martillo", 0.7)
	for unit in battle.selected_units:
		if unit.is_worker:
			unit.order_build(site)
	if not keep:
		cancel()
