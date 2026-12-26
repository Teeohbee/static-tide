class_name HomeCamera
extends CameraRig
# The game's own shots, kept out of the rough Home's walls instead of the ward's

const ROOM := 0.3
const FROM_WALLS_AFLOAT := 1.9
const NEAR_ENOUGH := 0.3

var water: HomeWater

func _init(rig_camera: Camera3D, rig_barge: Barge, rig_walker: Walker, home_water: HomeWater) -> void:
	super(rig_camera, rig_barge, rig_walker, null)
	water = home_water

func _is_open_afloat(point: Vector3) -> bool:
	return water.wall_clearance(point) > FROM_WALLS_AFLOAT

func _is_open_ashore(point: Vector3) -> bool:
	for circle: Array in walker.map.circles_near(walker.position.y):
		if Vector2(point.x, point.z).distance_to(circle[0]) < circle[1] + ROOM and point.y < walker.position.y + 2.2:
			return false
	return not _in_the_tug(point) and water.wall_clearance(point) > ROOM

func _in_the_tug(point: Vector3) -> bool:
	var off := point - barge.position
	var along := clampf(off.dot(barge.forward()), -2.9, 2.9)
	return point.y < BARGE_TOP and Vector2(off.x, off.z).distance_to(Vector2(barge.forward().x, barge.forward().z) * along) < 1.7

func _walk_target() -> Transform3D:
	var head := walker.global_position + Vector3(0, 1.3, 0)
	var turn := Basis(Vector3.UP, yaw)
	var behind := turn * Basis(Vector3.RIGHT, -tilt) * (WALK_OFFSET - Vector3(0, 1.3, 0))
	var eye := pull_in(walker.global_position + Vector3(0, 1.6, 0), head + behind, _is_open_ashore)
	var closeness := _closeness(eye, head)
	var raised := eye + Vector3(0, closeness, 0)
	if _is_open_ashore(raised):
		eye = raised
	return Transform3D(Basis.looking_at(head + turn * Vector3(0, maxf(-tilt, 0.0) * LOOK_UP_LIFT, -1.2 - closeness) - eye), eye)

func clear_yaw(wanted_yaw: float) -> float:
	var from := walker.global_position + Vector3(0, 1.6, 0)
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var want := walker.global_position + Basis(Vector3.UP, wanted_yaw + turn) * WALK_OFFSET
		if pull_in(from, want, _is_open_ashore).distance_to(want) < NEAR_ENOUGH:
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
		if _is_open_ashore(eye) and _sees(eye, speaker) and _sees(eye, head) and _distance_to_segment(head, eye, speaker) > FISHER_CLEARANCE:
			return Transform3D(Basis.looking_at(middle - eye), eye)
	return _walk_target()

func _sees(eye: Vector3, head: Vector3) -> bool:
	const STEPS := 12
	for i in range(1, STEPS):
		if water.wall_clearance(eye.lerp(head, float(i) / STEPS)) <= 0.0 and not _in_a_niche(eye.lerp(head, float(i) / STEPS)):
			return false
	return true

# The kitchen counts as solid all through, though its counters are open
func _in_a_niche(p: Vector3) -> bool:
	return HomePlan.BLOCK.has_point(HomePlan.from_ward(Vector2(p.x, p.z))) and p.y < water.plan.terrace_y()

func _sail_target() -> Transform3D:
	var turn := Basis(Vector3.UP, yaw + swing) * Basis(Vector3.RIGHT, -tilt)
	var pivot := barge.position + SAIL_PIVOT
	var astern := turn * (SAIL_OFFSET - SAIL_PIVOT)
	var above := pivot + Vector3(0, astern.y, 0)
	var eye := pull_in(above, pivot + astern, _is_open_afloat)
	eye.y += (1.0 - eye.distance_to(above) / Vector2(astern.x, astern.z).length()) * 1.2
	var ahead := barge.velocity / maxf(barge.max_speed, 0.01) * LOOK_AHEAD
	ahead.y = 0.0
	var focus := pivot + turn * (SAIL_FOCUS - SAIL_PIVOT) + ahead.limit_length(LOOK_AHEAD)
	return Transform3D(Basis.looking_at(focus - eye), eye)
