class_name BattleGrid
extends RefCounted

const DEFAULT_SIZE := 76

var size := 0
var solid := PackedByteArray()
var owners: Dictionary = {}
var astar := AStarGrid2D.new()

func _init(map_size: int = DEFAULT_SIZE) -> void:
	size = map_size
	solid.resize(size * size)
	solid.fill(0)
	astar.region = Rect2i(0, 0, size, size)
	astar.cell_size = Vector2(1, 1)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()

func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size and cell.y < size

func is_solid(cell: Vector2i) -> bool:
	if not in_bounds(cell):
		return true
	return solid[cell.y * size + cell.x] != 0

func block(cell: Vector2i, owner: Object) -> void:
	if not in_bounds(cell):
		return
	solid[cell.y * size + cell.x] = 1
	astar.set_point_solid(cell, true)
	owners[cell] = owner

func unblock(cell: Vector2i, owner: Object) -> void:
	if not in_bounds(cell):
		return
	if owners.get(cell) == owner:
		owners.erase(cell)
		solid[cell.y * size + cell.x] = 0
		astar.set_point_solid(cell, false)

func block_rect(rect: Rect2i, owner: Object) -> void:
	for z in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			block(Vector2i(x, z), owner)

func unblock_rect(rect: Rect2i, owner: Object) -> void:
	for z in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			unblock(Vector2i(x, z), owner)

func nearest_open(cell: Vector2i, max_radius: int = 12) -> Vector2i:
	if in_bounds(cell) and not is_solid(cell):
		return cell
	for radius in range(1, max_radius + 1):
		for dz in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if absi(dx) != radius and absi(dz) != radius:
					continue
				var candidate := cell + Vector2i(dx, dz)
				if in_bounds(candidate) and not is_solid(candidate):
					return candidate
	return Vector2i(-1, -1)

func find_path(from: Vector2, to: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var start := nearest_open(Vector2i(floori(from.x), floori(from.y)))
	var goal := nearest_open(Vector2i(floori(to.x), floori(to.y)))
	if start.x < 0 or goal.x < 0:
		return out
	for cell in astar.get_id_path(start, goal):
		out.append(Vector2(cell.x + 0.5, cell.y + 0.5))
	return out

func can_place(top_left: Vector2i, footprint: int) -> bool:
	for dz in footprint:
		for dx in footprint:
			if is_solid(top_left + Vector2i(dx, dz)):
				return false
	return true

func free_spot_near(rect: Rect2, preferred: Vector2, max_radius: int = 6) -> Vector2:
	var cell := Vector2i(floori(preferred.x), floori(preferred.y))
	for radius in range(1, max_radius + 1):
		for dz in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var candidate := cell + Vector2i(dx, dz)
				if not in_bounds(candidate) or is_solid(candidate):
					continue
				if rect.has_point(Vector2(candidate) + Vector2(0.5, 0.5)):
					continue
				return Vector2(candidate.x + 0.5, candidate.y + 0.5)
	return Vector2(clampf(preferred.x, 0.6, float(size) - 0.6), clampf(preferred.y, 0.6, float(size) - 0.6))
