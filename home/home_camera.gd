class_name HomeCamera
extends CameraRig
# The game's shots, kept out of what stands on Home's rooftop

const WALK_OFFSET := Vector3(0, 2.2, 4.6)  # Behind and a little above the fisher on foot
const EYES := Vector3(0, 1.62, 0)
const LOOK_UP_LIFT := 4.0  # Metres the walk shot's aim rises per radian looked up
const BARGE_TOP := 4.6
const MENU_SHIFT := 1.0  # Metres the talk shot aims right of the pair when a menu is beside them
const FISHER_CLEARANCE := 0.35  # The talk shot never looks at the speaker through the fisher's head
const TITLE_DRIFT_SPEED := 0.06
const REST_EYE := Vector3(-5.4, 2.6, -7.6)  # In the barge's frame
const REST_LOOK := Vector3(-0.2, 2.3, 0.2)  # The wheelhouse and the lamp on it
const ROOM := 0.3
const TITLE_EYE := Vector3(-11.0, 6.4, 28.0)
const TITLE_LOOK := Vector3(3.0, 5.4, 0)
const RESTS_OFF_THE_SEA_SIDE := Vector3(-1, 1, 1)

var solids := RooftopPlan.solids()

func _target(shot: Shot) -> Transform3D:
	match shot:
		Shot.TITLE:
			return _title_target()
		Shot.FIRST_PERSON:
			return Transform3D(Basis.from_euler(Vector3(-tilt, yaw, 0)), walker.global_position + EYES)
		Shot.TALK:
			return _talk_target()
		Shot.REST:
			return _rest_target()
	return _walk_target()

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

func _closeness(eye: Vector3, head: Vector3) -> float:
	return 1.0 - clampf(eye.distance_to(head) / WALK_OFFSET.length(), 0.0, 1.0)

# Where the talk shot would like to stand, best first: side on from either side, then over either shoulder, then from past
# the speaker
static func talk_eyes(middle: Vector3, head: Vector3, along: Vector3) -> Array[Vector3]:
	var across := along.cross(Vector3.UP).normalized()
	var eyes: Array[Vector3] = []
	for side: float in [1.0, -1.0]:
		eyes.append(middle + across * side * 3.4 + Vector3(0, 0.6, 0) - along * 1.2)
	for side: float in [1.0, -1.0]:
		eyes.append(head - along * 2.2 + across * side * 0.9 + Vector3(0, 0.45, 0))
	for side: float in [1.0, -1.0]:
		eyes.append(middle + across * side * 3.4 + Vector3(0, 0.6, 0) + along * 1.2)
	return eyes

# Someone behind a counter is seen from out over the rail, past the fisher's shoulder
static func stall_eyes(head: Vector3, along: Vector3) -> Array[Vector3]:
	var across := along.cross(Vector3.UP).normalized()
	return [head - along * 2.6 - across * 2.2 + Vector3(0, 0.4, 0), head - along * 2.6 + across * 2.2 + Vector3(0, 0.4, 0)]

static func _distance_to_segment(p: Vector3, a: Vector3, b: Vector3) -> float:
	return Geometry3D.get_closest_point_to_segment(p, a, b).distance_to(p)
