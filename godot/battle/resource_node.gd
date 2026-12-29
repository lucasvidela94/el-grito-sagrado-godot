class_name ResourceNode
extends Node2D

var battle: BattleScreen
var type_key := ""
var def: NodeDef = NodeDef.new()
var kind := "m"
var amount := 0.0
var max_amount := 0.0
var radius := 0.6
var cell := Vector2i.ZERO
var alive := true
var spot := Vector2.ZERO
var anim: SheetAnim

func setup(owner_battle: BattleScreen, type_name: String, point: Vector2) -> void:
	battle = owner_battle
	type_key = type_name
	def = GameData.node(type_name)
	kind = def.kind
	amount = def.amount
	max_amount = amount
	spot = point
	cell = Vector2i(floori(point.x), floori(point.y))
	position = Iso.project(point.x, point.y)
	var sprite := Sprite2D.new()
	add_child(sprite)
	anim = SheetAnim.new(sprite, def.sprite_key)
	anim.set_static("idle", int(point.x * 13.0 + point.y * 7.0))

func pos_u() -> Vector2:
	return spot

func edge_distance(point: Vector2) -> float:
	return maxf(0.0, spot.distance_to(point) - radius)

func take(amount_taken: float) -> float:
	var taken := minf(amount_taken, amount)
	amount -= taken
	if amount <= 0.0:
		deplete()
	return taken

func deplete() -> void:
	if not alive:
		return
	alive = false
	battle.release_node(self)
	queue_free()
