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
	barge.position = WardPlaces.BARGE_START
	barge.heading = 1.0
	rig.yaw = 0.0
	rig.snap(CameraRig.Shot.SAIL)
	assert_float(rig.yaw).is_equal(1.0)
	var behind := barge.position + Basis(Vector3.UP, 1.0) * CameraRig.SAIL_OFFSET
	assert_vector(camera.global_position).is_equal_approx(behind, Vector3.ONE * 0.001)

func test_the_sail_camera_slides_off_a_wall_instead_of_sitting_in_its_balconies() -> void:
	barge.position = Vector3(-12.0, 0, -20.0)
	barge.heading = 0.8
	rig.yaw = 0.8
	var eye := rig.target(CameraRig.Shot.SAIL).origin
	assert_float(WardPlaces.wall_clearance(eye)).is_greater(CameraRig.PAST_THE_GALLERIES - 0.2)

func test_the_sail_camera_never_looks_through_the_crane() -> void:
	barge.position = Vector3(4.3, 0, -19.0)
	barge.heading = PI
	rig.yaw = PI
	assert_float(rig.target(CameraRig.Shot.SAIL).origin.z).is_greater(WardPlaces.CRANE_MAST.y)

func test_snapping_ashore_keeps_the_way_the_player_turned_it() -> void:
	_ashore_on_a_quay(Rect2(480, 480, 40, 40))
	barge.heading = 1.0
	rig.yaw = 0.5
	rig.snap(CameraRig.Shot.WALK)
	assert_float(rig.yaw).is_equal(0.5)

func test_the_camera_eases_toward_its_shot_rather_than_jumping() -> void:
	barge.position = WardPlaces.BARGE_START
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

func test_the_walk_camera_turns_away_from_a_wall_behind_the_fisher() -> void:
	var into_the_wall := WardPlaces.FACING_OUT_B
	walker.position = WardPlaces.on_front_b(5.0, 1.95, WardPlaces.GALLERY_B_Y)
	assert_float(rig.clear_yaw(into_the_wall)).is_not_equal(into_the_wall)
	rig.yaw = rig.clear_yaw(into_the_wall)
	assert_bool(rig.is_open(rig.target(CameraRig.Shot.WALK).origin)).is_true()

func test_fishing_watches_from_the_open_water_side() -> void:
	for heading: float in [0.0, PI / 2, PI, -PI / 2]:
		barge.position = WardPlaces.SPOTS.canal
		barge.heading = heading
		barge.rotation.y = heading
		var eye := rig.target(CameraRig.Shot.FISHING).origin
		assert_bool(rig.is_open_above(eye)).override_failure_message("heading %s" % heading).is_true()

func test_the_title_shot_drifts_over_time() -> void:
	var first := rig.target(CameraRig.Shot.TITLE).origin
	rig.update(10.0, CameraRig.Shot.TITLE)
	assert_vector(rig.target(CameraRig.Shot.TITLE).origin).is_not_equal(first)

# The fishing shots keep the float in the picture wherever a cast lands, whichever way the barge points
func test_every_fishing_shot_keeps_the_float_in_frame() -> void:
	barge.position = WardPlaces.SPOTS.canal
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
	barge.position = WardPlaces.SPOTS.canal
	barge.heading = 0.0
	camera.global_transform = rig.target(CameraRig.Shot.FISH_LAND)
	assert_bool(camera.is_position_in_frustum(barge.to_global(Barge.BOW_DECK + Vector3(0, 0.8, 0)))).is_true()

func test_the_fishing_shots_ease_toward_their_mark() -> void:
	barge.position = WardPlaces.SPOTS.canal
	barge.show_line(barge.cast_point(15.0))
	camera.global_position = barge.position + Vector3(0, 40, 0)
	var start_distance := camera.global_position.distance_to(rig.target(CameraRig.Shot.FISH_FLOAT).origin)
	rig.update(1.0 / 60.0, CameraRig.Shot.FISH_FLOAT)
	var distance := camera.global_position.distance_to(rig.target(CameraRig.Shot.FISH_FLOAT).origin)
	assert_float(distance).is_less(start_distance)
	assert_float(distance).is_greater(start_distance * 0.8)
	barge.hide_line()

func test_a_kick_tips_the_camera_and_eases_back() -> void:
	barge.position = WardPlaces.SPOTS.canal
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

func test_the_sail_camera_looks_ahead_not_down_at_the_water() -> void:
	barge.position = Vector3(30, 0, 10)
	barge.heading = -PI / 2
	rig.yaw = barge.heading
	var shot := rig.target(CameraRig.Shot.SAIL)
	var look := -shot.basis.z
	var pitch_down := rad_to_deg(asin(-look.y))
	assert_float(shot.origin.y).is_less(6.5)
	assert_float(pitch_down).is_between(0.0, 15.0)

func test_the_sail_camera_keeps_its_full_distance_on_open_water() -> void:
	barge.position = Vector3(30, 0, 10)
	barge.heading = -PI / 2
	rig.yaw = barge.heading
	var eye := rig.target(CameraRig.Shot.SAIL).origin
	assert_vector(eye).is_equal_approx(barge.position + Basis(Vector3.UP, barge.heading) * CameraRig.SAIL_OFFSET, Vector3.ONE * 0.001)

func test_under_way_the_sail_camera_looks_further_ahead() -> void:
	barge.position = Vector3(30, 0, 10)
	barge.heading = -PI / 2
	rig.yaw = barge.heading
	var still := _sight_point(rig.target(CameraRig.Shot.SAIL))
	barge.velocity = barge.forward() * barge.max_speed
	var moving := _sight_point(rig.target(CameraRig.Shot.SAIL))
	assert_float(moving.x - still.x).is_between(2.5, 3.5)

func _settle_from_far(start_yaw: float) -> Array:
	barge.position = WardPlaces.BARGE_START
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

func test_the_sail_camera_never_ends_up_inside_a_tower_or_a_deck() -> void:
	for spot: Vector3 in WardPlaces.SPOTS.values() + [WardPlaces.BARGE_START] + WardPlaces.DOCKS.values().map(func(d: Dictionary) -> Vector3: return d.barge):
		for eighth in 8:
			barge.position = spot
			barge.heading = eighth * TAU / 8.0
			rig.yaw = barge.heading
			var eye := rig.target(CameraRig.Shot.SAIL).origin
			assert_bool(rig.is_open(eye)).override_failure_message("%s heading %d/8: %s" % [spot, eighth, eye]).is_true()

func test_the_sail_camera_never_stands_on_a_deck() -> void:
	var decks := WardDecks.of_the_ward()
	rig.walk_map = decks
	for x in range(-10, 11, 2):
		for z in range(6, 34, 2):
			for eighth in 8:
				barge.position = Vector3(x, 0, z)
				barge.heading = eighth * TAU / 8.0
				if WardPlaces.hull_clearance(barge.position, barge.heading) < 0.0:
					continue
				rig.yaw = barge.heading
				var eye := rig.target(CameraRig.Shot.SAIL).origin
				assert_bool(decks.is_on_a_deck(eye)).override_failure_message("%s heading %d/8: %s" % [barge.position, eighth, eye]).is_false()

func test_the_fisher_is_never_hidden_by_a_wall_or_a_landmark_when_one_side_is_clear() -> void:
	const SHOTS := [CameraRig.Shot.FISH_CAST, CameraRig.Shot.FISH_FIGHT, CameraRig.Shot.FISH_LAND]
	for spot: Vector3 in WardPlaces.SPOTS.values():
		for around in 8:
			barge.position = spot + Vector3(2.5, 0, 0).rotated(Vector3.UP, around * TAU / 8.0)
			for eighth in 8:
				barge.heading = eighth * TAU / 8.0
				if WardPlaces.hull_clearance(barge.position, barge.heading) < 0.0:
					continue
				if maxf(rig.fishing_view(1.0), rig.fishing_view(-1.0)) < 0.3:
					continue
				var bow := barge.position + Basis(Vector3.UP, barge.heading) * (Barge.BOW_DECK + Vector3(0, 1.2, 0))
				for shot: CameraRig.Shot in SHOTS:
					var eye := rig.target(shot).origin
					assert_float(WardPlaces.sight_clearance(eye, bow)).override_failure_message(
						"%s heading %d/8 shot %d" % [barge.position, eighth, shot]).is_greater(0.0)
