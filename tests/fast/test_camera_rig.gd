extends GdUnitTestSuite
# The camera rig: where each shot looks from, and how the camera keeps out of walls and people ashore.

const FAR_QUAY := Vector3(500, 0, 500)  # Well away from the ward's canals, so only the test's walk map counts

var camera: Camera3D
var barge: Barge
var walker: Walker
var walk_map: WalkMap
var rig: CameraRig

func before_test() -> void:
	camera = auto_free(Camera3D.new())
	add_child(camera)
	barge = auto_free(Barge.new())
	add_child(barge)
	walker = auto_free(Walker.new())
	add_child(walker)
	walk_map = WalkMap.new(0.0)
	rig = CameraRig.new(camera, barge, walker, walk_map)

func _ashore_on_a_quay(quay: Rect2) -> void:
	walk_map.add_area(quay)
	walker.position = FAR_QUAY
	barge.position = FAR_QUAY + Vector3(60, 0, 60)  # Moored out of the way

func test_snapping_afloat_looks_from_behind_the_barge() -> void:
	barge.position = WardBuilder.BARGE_START
	barge.heading = 1.0
	rig.yaw = 0.0
	rig.snap(CameraRig.Shot.SAIL)
	assert_float(rig.yaw).is_equal(1.0)
	var behind := barge.position + Basis(Vector3.UP, 1.0) * CameraRig.SAIL_OFFSET
	assert_vector(camera.global_position).is_equal_approx(behind, Vector3.ONE * 0.001)

func test_snapping_ashore_keeps_the_way_the_player_turned_it() -> void:
	_ashore_on_a_quay(Rect2(480, 480, 40, 40))
	barge.heading = 1.0
	rig.yaw = 0.5
	rig.snap(CameraRig.Shot.WALK)
	assert_float(rig.yaw).is_equal(0.5)

func test_the_camera_eases_toward_its_shot_rather_than_jumping() -> void:
	barge.position = WardBuilder.BARGE_START
	camera.global_position = barge.position + Vector3(0, 50, 0)
	var start_distance := camera.global_position.distance_to(rig.target(CameraRig.Shot.SAIL).origin)
	rig.update(1.0 / 60.0, CameraRig.Shot.SAIL)
	var distance := camera.global_position.distance_to(rig.target(CameraRig.Shot.SAIL).origin)
	assert_float(distance).is_less(start_distance)
	assert_float(distance).is_greater(1.0)

func test_held_the_camera_stays_where_a_tool_put_it() -> void:
	var placed := Transform3D(Basis.IDENTITY, Vector3(1, 2, 3))
	camera.global_transform = placed
	rig.hold = true
	rig.update(1.0, CameraRig.Shot.SAIL)
	assert_vector(camera.global_position).is_equal(placed.origin)

func test_the_walk_camera_stops_short_of_a_person_behind_the_fisher() -> void:
	_ashore_on_a_quay(Rect2(480, 480, 40, 40))
	walk_map.add_circle(Vector2(FAR_QUAY.x, FAR_QUAY.z + 3.0), 0.5)  # Someone standing just behind
	rig.yaw = 0.0  # Looking from +z, straight through them
	var eye := rig.target(CameraRig.Shot.WALK).origin
	assert_float(eye.z).is_less(FAR_QUAY.z + 3.0 - 0.5)

func test_the_walk_camera_turns_away_from_a_wall_when_the_fisher_steps_ashore() -> void:
	# The quay ends right behind the fisher, so the usual view from behind would be inside the wall
	_ashore_on_a_quay(Rect2(490, 480, 20, 20.5))
	var clear := rig.clear_yaw(0.0)
	assert_float(clear).is_not_equal(0.0)
	var want := walker.global_position + Basis(Vector3.UP, clear) * CameraRig.WALK_OFFSET
	assert_vector(rig.pull_in(walker.global_position + Vector3(0, 1.6, 0), want)).is_equal_approx(want, Vector3.ONE * 0.3)

func test_fishing_watches_from_the_open_water_side() -> void:
	for heading: float in [0.0, PI / 2, PI, -PI / 2]:
		barge.position = WardBuilder.SPOTS.canal
		barge.heading = heading
		barge.rotation.y = heading
		var eye := rig.target(CameraRig.Shot.FISHING).origin
		assert_bool(WardBuilder.in_water(eye, 0.5)).override_failure_message("heading %s" % heading).is_true()

func test_the_title_shot_drifts_over_time() -> void:
	var first := rig.target(CameraRig.Shot.TITLE).origin
	rig.update(10.0, CameraRig.Shot.TITLE)
	assert_vector(rig.target(CameraRig.Shot.TITLE).origin).is_not_equal(first)

# The fishing shots keep the float in the picture wherever a cast lands, whichever way the barge points
func test_every_fishing_shot_keeps_the_float_in_frame() -> void:
	barge.position = WardBuilder.SPOTS.canal
	for heading: float in [0.0, PI / 2, PI, -PI / 2]:
		barge.heading = heading
		barge.rotation.y = heading
		for cast_distance: float in [10.0, 15.0, 20.0]:
			for run: float in [-2.5, 0.0, 2.5]:
				var float_at: Vector3 = barge.cast_point(cast_distance) + barge.basis.x * run
				barge.show_line(float_at)
				for shot: CameraRig.Shot in [CameraRig.Shot.FISH_CAST, CameraRig.Shot.FISH_FLOAT, CameraRig.Shot.FISH_FIGHT]:
					camera.global_transform = rig.target(shot)
					assert_bool(camera.is_position_in_frustum(float_at)) \
						.override_failure_message("shot %s heading %s cast %s run %s" % [shot, heading, cast_distance, run]) \
						.is_true()
	barge.hide_line()

func test_the_landing_shot_looks_at_the_bow() -> void:
	barge.position = WardBuilder.SPOTS.canal
	barge.heading = 0.0
	camera.global_transform = rig.target(CameraRig.Shot.FISH_LAND)
	assert_bool(camera.is_position_in_frustum(barge.to_global(Barge.BOW_DECK + Vector3(0, 0.8, 0)))).is_true()

func test_the_fishing_shots_ease_toward_their_mark() -> void:
	barge.position = WardBuilder.SPOTS.canal
	barge.show_line(barge.cast_point(15.0))
	camera.global_position = barge.position + Vector3(0, 40, 0)
	var start_distance := camera.global_position.distance_to(rig.target(CameraRig.Shot.FISH_FLOAT).origin)
	rig.update(1.0 / 60.0, CameraRig.Shot.FISH_FLOAT)
	var distance := camera.global_position.distance_to(rig.target(CameraRig.Shot.FISH_FLOAT).origin)
	assert_float(distance).is_less(start_distance)
	assert_float(distance).is_greater(start_distance * 0.8)
	barge.hide_line()

func test_a_kick_tips_the_camera_and_eases_back() -> void:
	barge.position = WardBuilder.SPOTS.canal
	barge.show_line(barge.cast_point(15.0))
	rig.snap(CameraRig.Shot.FISH_FIGHT)
	var settled := camera.global_basis.z
	rig.kick(deg_to_rad(2.0))
	rig.update(1.0 / 60.0, CameraRig.Shot.FISH_FIGHT)
	assert_float(rad_to_deg(camera.global_basis.z.angle_to(settled))).is_greater(1.0)
	for frame in 30:
		rig.update(1.0 / 60.0, CameraRig.Shot.FISH_FIGHT)
	assert_float(rad_to_deg(camera.global_basis.z.angle_to(settled))).is_less(0.2)
	barge.hide_line()

# Where a shot's line of sight comes down to the height the sail shot looks at
func _sight_point(shot_transform: Transform3D) -> Vector3:
	var ahead := -shot_transform.basis.z
	return shot_transform.origin + ahead * ((CameraRig.SAIL_FOCUS.y - shot_transform.origin.y) / ahead.y)

func test_the_sail_camera_stays_over_open_water_turned_side_on_in_the_side_canal() -> void:
	for z in range(-6, -46, -4):
		for heading: float in [PI / 2, -PI / 2]:
			barge.position = Vector3(27, 0, z)
			barge.heading = heading
			rig.yaw = heading
			var eye := rig.target(CameraRig.Shot.SAIL).origin
			assert_bool(rig.is_open(eye)).override_failure_message("side canal z=%d heading %.2f: camera at %s" % [z, heading, eye]).is_true()

func test_the_sail_camera_sits_low_and_looks_along_the_canal_not_down_at_the_water() -> void:
	barge.position = Vector3(0, 0, 0)
	barge.heading = -PI / 2
	rig.yaw = barge.heading
	var shot := rig.target(CameraRig.Shot.SAIL)
	var look := -shot.basis.z
	var pitch_down := rad_to_deg(asin(-look.y))
	assert_float(shot.origin.y).is_less(3.5)
	assert_float(pitch_down).is_between(0.0, 6.0)

func test_the_sail_camera_keeps_its_full_distance_down_an_open_canal() -> void:
	barge.position = Vector3(0, 0, 0)
	barge.heading = -PI / 2
	rig.yaw = barge.heading
	var eye := rig.target(CameraRig.Shot.SAIL).origin
	assert_vector(eye).is_equal_approx(barge.position + Basis(Vector3.UP, barge.heading) * CameraRig.SAIL_OFFSET, Vector3.ONE * 0.001)

func test_under_way_the_sail_camera_looks_further_ahead() -> void:
	barge.position = Vector3(0, 0, 0)
	barge.heading = -PI / 2
	rig.yaw = barge.heading
	var still := _sight_point(rig.target(CameraRig.Shot.SAIL))
	barge.velocity = barge.forward() * barge.max_speed
	var moving := _sight_point(rig.target(CameraRig.Shot.SAIL))
	assert_float(moving.x - still.x).is_between(2.5, 3.5)

func _settle_from_far(start_yaw: float) -> Array:
	barge.position = WardBuilder.BARGE_START
	barge.heading = 0.6
	var settled := []
	for fps: int in [30, 60]:
		camera.global_transform = Transform3D(Basis.IDENTITY, barge.position + Vector3(0, 30, 20))
		rig.yaw = start_yaw
		for frame: int in fps:
			rig.update(1.0 / fps, CameraRig.Shot.SAIL)
		settled.append(camera.global_position)
	return settled

func test_the_follow_camera_settles_the_same_at_thirty_and_sixty_frames_a_second() -> void:
	var settled := _settle_from_far(0.6)
	assert_float(settled[0].distance_to(settled[1])).is_less(0.01)

func test_still_swinging_round_behind_the_barge_it_settles_within_a_few_centimetres() -> void:
	var settled := _settle_from_far(0.0)
	assert_float(settled[0].distance_to(settled[1])).is_less(0.05)

func test_backed_over_a_quay_the_sail_camera_rises_over_its_lamp_posts() -> void:
	walk_map.add_area(Rect2(-20, WardBuilder.CANAL_HALF, 40, 8))
	barge.position = Vector3(0, 0, WardBuilder.CANAL_HALF + 0.5 - CameraRig.SAIL_OFFSET.z)
	walk_map.add_circle(Vector2(0, barge.position.z + CameraRig.SAIL_OFFSET.z), 0.25)
	barge.heading = 0.0
	rig.yaw = 0.0
	var eye := rig.target(CameraRig.Shot.SAIL).origin
	assert_vector(Vector3(eye.x, 0, eye.z)).is_equal_approx(barge.position + CameraRig.SAIL_OFFSET * Vector3(1, 0, 1), Vector3.ONE * 0.001)
	assert_float(eye.y).is_greater(WardBuilder.QUAY_HEIGHT + 4.45)  # Over the top of the post, not through it

func test_pulled_in_in_the_side_canal_the_sail_camera_keeps_clear_of_the_walls() -> void:
	for heading: float in [PI / 2, -PI / 2]:
		barge.position = Vector3(27, 0, -24)
		barge.heading = heading
		rig.yaw = heading
		var eye := rig.target(CameraRig.Shot.SAIL).origin
		assert_float(eye.x).is_between(WardBuilder.SIDE.x + 0.4, WardBuilder.SIDE.y - 0.4)
