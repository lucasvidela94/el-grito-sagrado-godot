class_name Iso
extends RefCounted

const PPU := 64.0
const C25 := 0.9063077870366499
const S25 := 0.4226182617406994
const SE40 := 0.6427876096865394

static func project(x: float, z: float) -> Vector2:
	return Vector2((x * C25 - z * S25) * PPU, -(x * S25 + z * C25) * SE40 * PPU)

static func project_u(point: Vector2) -> Vector2:
	return project(point.x, point.y)

static func unproject(local: Vector2) -> Vector2:
	var u := local.x / PPU
	var w := -local.y / (PPU * SE40)
	return Vector2(C25 * u + S25 * w, -S25 * u + C25 * w)

static func depth(point: Vector2) -> float:
	return point.x * S25 + point.y * C25
