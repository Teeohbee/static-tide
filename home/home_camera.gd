class_name HomeCamera
extends CameraRig
# The game's shots, kept out of what stands on Home's rooftop

const ROOM := 0.3
const NEAR_ENOUGH := 0.3
const TITLE_EYE := Vector3(-11.0, 6.4, 28.0)
const TITLE_LOOK := Vector3(3.0, 5.4, 0)
const RESTS_OFF_THE_SEA_SIDE := Vector3(-1, 1, 1)

var solids := RooftopPlan.solids()

func _is_open_here(point: Vector3) -> bool:
	for circle: Array in walker.map.circles_near(walker.position.y):
		if Vector2(point.x, point.z).distance_to(circle[0]) < float(circle[1]) + ROOM and point.y < walker.position.y + 2.2:
			return false
	return not _in_the_tug(point) and _is_clear_of_walls(point, ROOM)

func _is_clear_of_walls(point: Vector3, room: float) -> bool:
	return solids.all(func(box: AABB) -> bool: return not box.grow(room).has_point(point))

func _in_the_tug(point: Vector3) -> bool:
	var off := point - barge.position
	var along := clampf(off.dot(barge.forward()), -2.9, 2.9)
	return point.y < BARGE_TOP and Vector2(off.x, off.z).distance_to(Vector2(barge.forward().x, barge.forward().z) * along) < 1.7

func _walk_target() -> Transform3D:
	var head := walker.global_position + Vector3(0, 1.3, 0)
	var turn := Basis(Vector3.UP, yaw)
	var behind := turn * Basis(Vector3.RIGHT, -tilt) * (WALK_OFFSET - Vector3(0, 1.3, 0))
	var eye := pull_in(walker.global_position + Vector3(0, 1.6, 0), head + behind, _is_open_here)
	var closeness := _closeness(eye, head)
	var raised := eye + Vector3(0, closeness, 0)
	if _is_open_here(raised):
		eye = raised
	return Transform3D(Basis.looking_at(head + turn * Vector3(0, maxf(-tilt, 0.0) * LOOK_UP_LIFT, -1.2 - closeness) - eye), eye)

func clear_yaw(wanted_yaw: float) -> float:
	var from := walker.global_position + Vector3(0, 1.6, 0)
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var want := walker.global_position + Basis(Vector3.UP, wanted_yaw + turn) * WALK_OFFSET
		if pull_in(from, want, _is_open_here).distance_to(want) < NEAR_ENOUGH:
			return wanted_yaw + turn
	return wanted_yaw

func _talk_target() -> Transform3D:
	var head := walker.global_position + Vector3(0, 1.3, 0)
	var speaker := talk_focus + Vector3(0, 1.3, 0)
	var along := talk_focus - walker.global_position
	along.y = 0
	along = along.normalized()
	var middle := (head + speaker) / 2.0
	for eye in talk_eyes(middle, head, along) + stall_eyes(head, along):
		if _is_open_here(eye) and _sees(eye, speaker) and _sees(eye, head) and _distance_to_segment(head, eye, speaker) > FISHER_CLEARANCE:
			var focus := middle
			if menu_beside:
				focus += Basis.looking_at(middle - eye).x * MENU_SHIFT
			return Transform3D(Basis.looking_at(focus - eye), eye)
	return _walk_target()

func _sees(eye: Vector3, head: Vector3) -> bool:
	return solids.all(func(box: AABB) -> bool: return box.intersects_segment(eye, head) == null)

# From the sea, over the roof to the city
func _title_target() -> Transform3D:
	var t := title_time * TITLE_DRIFT_SPEED
	var eye := TITLE_EYE + Vector3(sin(t) * 3.0, sin(t * 0.7) * 0.5, cos(t) * 1.5)
	return Transform3D(Basis.looking_at(TITLE_LOOK - eye), eye)

func _rest_target() -> Transform3D:
	return rests_at(barge.position, barge.heading)

func rests_at(tug: Vector3, heading: float) -> Transform3D:
	var turn := Basis(Vector3.UP, heading)
	var eye := tug + turn * (REST_EYE * RESTS_OFF_THE_SEA_SIDE)
	return Transform3D(Basis.looking_at(tug + turn * REST_LOOK - eye), eye)
