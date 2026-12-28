class_name Sight
extends RefCounted
# What somebody looking at the screen could make out at sea. No nodes of its own.

const SCREEN := 800.0  # Lines, whatever size the window is
const EDGE := 0.03  # Of the screen, too near its sides to notice
const RAY := 4.0  # Metres between looks for a building in the way
const CLEAR_OF := 14.0  # A light's own building doesn't hide it
const LIGHT_CARRIES := 250.0

# How many lines tall still water of this half-width is drawn, or 0 off the screen or behind something
static func lines_tall(camera: Camera3D, map: NightMap, at: Vector2, half: float) -> float:
	if not _is_in_view(camera, at) or _is_hidden(camera, map, at, 0.0):
		return 0.0
	var eye := Vector2(camera.global_position.x, camera.global_position.z)
	var away := (at - eye).normalized() * half
	var near := camera.unproject_position(Vector3(at.x - away.x, 0, at.y - away.y))
	var far := camera.unproject_position(Vector3(at.x + away.x, 0, at.y + away.y))
	return absf(near.y - far.y) * SCREEN / camera.get_viewport().get_visible_rect().size.y

static func sees_light(camera: Camera3D, map: NightMap, at: Vector2) -> bool:
	return Vector2(camera.global_position.x, camera.global_position.z).distance_to(at) < LIGHT_CARRIES and _is_in_view(camera, at) and not _is_hidden(camera, map, at, CLEAR_OF)

static func _is_in_view(camera: Camera3D, at: Vector2) -> bool:
	var point := Vector3(at.x, 0, at.y)
	if camera.is_position_behind(point):
		return false
	var size := camera.get_viewport().get_visible_rect().size
	var on_screen := camera.unproject_position(point) / size
	return Rect2(EDGE, 0, 1.0 - EDGE * 2.0, 1).has_point(on_screen)

static func _is_hidden(camera: Camera3D, map: NightMap, at: Vector2, short_of: float) -> bool:
	var eye := Vector2(camera.global_position.x, camera.global_position.z)
	var far := eye.distance_to(at) - short_of
	var way := (at - eye).normalized()
	for i in range(1, floori(far / RAY)):
		if map.clearance(eye + way * i * RAY, true) < 0.0:
			return true
	return false
