class_name EntityRegistry
extends RefCounted

var units: Array[Unit] = []
var buildings: Array[Building] = []
var nodes: Array[ResourceNode] = []
var dying: Array[Unit] = []

func add_unit(unit: Unit) -> void:
	units.append(unit)

func add_building(building: Building) -> void:
	buildings.append(building)

func add_node(node: ResourceNode) -> void:
	nodes.append(node)

func remove_unit(unit: Unit) -> void:
	units.erase(unit)
	dying.append(unit)

func remove_building(building: Building) -> void:
	buildings.erase(building)

func remove_node(node: ResourceNode) -> void:
	nodes.erase(node)

func tick_units(delta: float) -> void:
	for unit in units.duplicate():
		if is_instance_valid(unit):
			unit.tick(delta)

func tick_buildings(delta: float) -> void:
	for building in buildings.duplicate():
		if is_instance_valid(building):
			building.tick(delta)

func tick_dying(delta: float) -> void:
	for i in range(dying.size() - 1, -1, -1):
		var candidate: Variant = dying[i]
		if is_instance_valid(candidate):
			(candidate as Unit).tick(delta)
		else:
			dying.remove_at(i)

func alive_count(team_id: int) -> int:
	var total := 0
	for unit in units:
		if is_instance_valid(unit) and unit.alive and unit.team == team_id:
			total += 1
	return total

func find_enemy_near(team_id: int, point: Vector2, radius: float) -> Node2D:
	var best: Node2D = null
	var best_distance := 1e9
	for unit in units:
		if not is_instance_valid(unit) or not unit.alive or unit.team == team_id:
			continue
		var distance := maxf(0.0, point.distance_to(unit.spot) - unit.radius)
		if distance <= radius and distance < best_distance:
			best_distance = distance
			best = unit
	if best != null:
		return best
	for building in buildings:
		if not is_instance_valid(building) or not building.alive or building.team == team_id:
			continue
		var edge := building.edge_distance(point)
		if edge <= radius and edge < best_distance:
			best_distance = edge
			best = building
	return best

func nearest_drop(team_id: int, kind: String, from: Vector2) -> Building:
	var best: Building = null
	var best_distance := 1e9
	for building in buildings:
		if not is_instance_valid(building) or not building.alive or building.team != team_id or not building.complete:
			continue
		if not building.drop_kinds.contains(kind):
			continue
		var distance := building.edge_distance(from)
		if distance < best_distance:
			best_distance = distance
			best = building
	return best

func nearest_node(kind: String, from: Vector2, max_dist: float) -> ResourceNode:
	var best: ResourceNode = null
	var best_distance := max_dist
	for node in nodes:
		if not is_instance_valid(node) or not node.alive or node.kind != kind:
			continue
		var distance := maxf(0.0, from.distance_to(node.spot) - node.radius)
		if distance < best_distance:
			best_distance = distance
			best = node
	return best

func pick_entity(point: Vector2) -> Node2D:
	var best: Node2D = null
	var best_distance := 1e9
	for unit in units:
		if not is_instance_valid(unit) or not unit.alive:
			continue
		var distance := point.distance_to(unit.spot)
		if distance <= unit.radius + 0.5 and distance < best_distance:
			best_distance = distance
			best = unit
	if best != null:
		return best
	for building in buildings:
		if is_instance_valid(building) and building.alive and building.footprint_rect().grow(0.2).has_point(point):
			return building
	for node in nodes:
		if is_instance_valid(node) and node.alive and point.distance_to(node.spot) <= node.radius + 0.35:
			return node
	return null

func pop_cap(team_id: int) -> int:
	var total := 0
	for building in buildings:
		if is_instance_valid(building) and building.alive and building.team == team_id and building.complete:
			total += building.def.pop
	return mini(total, 50)

func pop_used(team_id: int) -> int:
	var total := 0
	for unit in units:
		if is_instance_valid(unit) and unit.alive and unit.team == team_id:
			total += unit.def.pop
	for building in buildings:
		if is_instance_valid(building) and building.alive and building.team == team_id:
			for queued in building.queue:
				total += GameData.unit(queued).pop
	return total
