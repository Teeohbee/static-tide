extends GdUnitTestSuite
# The camera's shots: where each looks from, and how it keeps out of walls and people

const FAR_QUAY := Vector3(500, 0, 500)  # Away from what stands on Home's rooftop
const OPEN_WATER := Vector3(100, 0, 40)

var camera: Camera3D
var tug: NightTug
var walker: Walker
var walk_map: WalkMap
var ashore: HomeCamera
var afloat: NightCamera
var map := NightMap.new()

func before_test() -> void:
	camera = auto_free(Camera3D.new())
	add_child(camera)
	tug = auto_free(NightTug.new())
	tug.sea = NightSea.new()
	tug.sea.swell = 0.0
	add_child(tug)
	tug.process_mode = Node.PROCESS_MODE_DISABLED
	tug.position = OPEN_WATER
	walker = auto_free(Walker.new())
	add_child(walker)
	walk_map = WalkMap.new(0.0)
	walk_map.add_area(Rect2(480, 480, 40, 40))
	walker.map = walk_map
	walker.position = FAR_QUAY
	ashore = HomeCamera.new(camera, tug, walker)
	afloat = NightCamera.new(camera, tug, map)

func _sail_from(heading: float) -> Transform3D:
	tug.heading = heading
	afloat.yaw = heading
	return afloat.target(CameraRig.Shot.SAIL)

func test_the_open_water_used_here_is_open() -> void:
	assert_float(map.clearance(Vector2(OPEN_WATER.x, OPEN_WATER.z))).is_greater(20.0)

func test_snapping_afloat_looks_from_behind_the_tug_at_its_full_distance() -> void:
	tug.heading = 1.0
	afloat.snap(CameraRig.Shot.SAIL)
	assert_float(afloat.yaw).is_equal(1.0)
	var behind := tug.position + Basis(Vector3.UP, 1.0) * NightCamera.SAIL_OFFSET
	assert_vector(camera.global_position).is_equal_approx(behind, Vector3.ONE * 0.001)

func test_snapping_ashore_keeps_the_way_the_player_turned_it() -> void:
	tug.heading = 1.0
	ashore.yaw = 0.5
	ashore.snap(CameraRig.Shot.WALK)
	assert_float(ashore.yaw).is_equal(0.5)

func test_the_camera_eases_toward_its_shot_rather_than_jumping() -> void:
	camera.global_position = tug.position + Vector3(0, 50, 0)
	var start_distance := camera.global_position.distance_to(_sail_from(0.0).origin)
	afloat.update(1.0 / 60.0, CameraRig.Shot.SAIL)
	var distance := camera.global_position.distance_to(afloat.target(CameraRig.Shot.SAIL).origin)
	assert_float(distance).is_less(start_distance)
	assert_float(distance).is_greater(1.0)

func test_held_the_camera_stays_where_a_tool_put_it() -> void:
	var placed := Transform3D(Basis.IDENTITY, Vector3(1, 2, 3))
	camera.global_transform = placed
	ashore.hold = true
	ashore.update(1.0, CameraRig.Shot.WALK)
	assert_vector(camera.global_position).is_equal(placed.origin)

func test_the_walk_camera_stops_short_of_a_person_behind_the_fisher() -> void:
	walk_map.add_circle(Vector2(FAR_QUAY.x, FAR_QUAY.z + 3.0), 0.5)
	assert_float(ashore.target(CameraRig.Shot.WALK).origin.z).is_less(FAR_QUAY.z + 3.0 - 0.5)

func test_the_title_shot_drifts_over_time() -> void:
	var first := ashore.target(CameraRig.Shot.TITLE).origin
	ashore.update(10.0, CameraRig.Shot.TITLE)
	assert_vector(ashore.target(CameraRig.Shot.TITLE).origin).is_not_equal(first)

# Where a shot's line of sight comes down to the height the sail shot looks at
func _sight_point(shot: Transform3D) -> Vector3:
	var ahead := -shot.basis.z
	return shot.origin + ahead * ((NightCamera.SAIL_FOCUS.y - shot.origin.y) / ahead.y)

func test_the_sail_camera_looks_ahead_not_down_at_the_water() -> void:
	var shot := _sail_from(-PI / 2)
	assert_float(shot.origin.y).is_less(6.5)
	assert_float(rad_to_deg(asin(shot.basis.z.y))).is_between(0.0, 15.0)

func test_under_way_the_sail_camera_looks_further_ahead() -> void:
	var still := _sight_point(_sail_from(-PI / 2))
	tug.velocity = tug.forward() * tug.max_speed
	var moving := _sight_point(afloat.target(CameraRig.Shot.SAIL))
	assert_float(moving.x - still.x).is_between(2.5, 3.5)

func _settle_from_far(start_yaw: float) -> Array:
	tug.heading = 0.6
	var settled := []
	for fps: int in [30, 60]:
		camera.global_transform = Transform3D(Basis.IDENTITY, tug.position + Vector3(0, 30, 20))
		afloat.yaw = start_yaw
		for frame: int in fps:
			afloat.update(1.0 / fps, CameraRig.Shot.SAIL)
		settled.append(camera.global_position)
	return settled

func test_the_follow_camera_settles_the_same_at_thirty_and_sixty_frames_a_second() -> void:
	var settled := _settle_from_far(0.6)
	assert_float(settled[0].distance_to(settled[1])).is_less(0.01)

func test_still_swinging_round_behind_the_tug_it_settles_within_a_few_centimetres() -> void:
	var settled := _settle_from_far(0.0)
	assert_float(settled[0].distance_to(settled[1])).is_less(0.05)

func test_the_sail_camera_never_ends_up_inside_anything_tall() -> void:
	for around in 16:
		var beside := NightLandmarks.TEMPLE + Vector2.from_angle(around * TAU / 16.0) * 14.0
		if map.clearance(beside) < BargeHull.RADIUS:
			continue
		tug.position = Vector3(beside.x, 0, beside.y)
		for eighth in 8:
			var eye := _sail_from(eighth * TAU / 8.0).origin
			assert_float(map.clearance(Vector2(eye.x, eye.z), true)).override_failure_message("%s heading %d/8: %s" % [beside, eighth, eye]).is_greater(0.0)

func test_looking_right_up_by_the_temples_gate_the_camera_stays_out_of_its_roof() -> void:
	afloat.tilt = CameraRig.SAIL_TILT.x
	var gate := TempleTop.along(NightLandmarks.TEMPLE, TempleTop.GATE)
	for off: float in [8.0, 11.0, 14.0]:
		for around in 16:
			var beside := gate + Vector2.from_angle(around * TAU / 16.0) * off
			if map.clearance(beside) < BargeHull.RADIUS:
				continue
			tug.position = Vector3(beside.x, 0, beside.y)
			for eighth in 8:
				var eye := _sail_from(eighth * TAU / 8.0).origin
				assert_float(NightMap.outside(NightMap.footprint("gate", gate, TempleTop.TURN), Vector2(eye.x, eye.z))).is_greater(0.0)

func test_a_shake_dies_away_within_a_third_of_a_second() -> void:
	const STEP := 1.0 / 60.0
	afloat.snap(CameraRig.Shot.SAIL)
	afloat.update(STEP, CameraRig.Shot.SAIL)
	var still := camera.global_position
	afloat.shake(1.0)
	afloat.update(STEP, CameraRig.Shot.SAIL)
	assert_float(camera.global_position.distance_to(still)).is_greater(0.02)
	for frame in 20:
		afloat.update(STEP, CameraRig.Shot.SAIL)
	assert_float(camera.global_position.distance_to(still)).is_less(0.01)
