extends GdUnitTestSuite
# The fisher at the rod: each beat of a cast moves the body, and the hands stay on the rod through all of them

const DT := 1.0 / 60.0

var barge: Barge

func before_test() -> void:
	barge = auto_free(Barge.new())
	add_child(barge)

func _tip(side: String) -> Vector3:
	return HarbourFigure.held_at(barge.fisher_figure, side)

func _frames(seconds: float, each := Callable()) -> void:
	for frame in roundi(seconds / DT):
		if each.is_valid():
			each.call()
		barge._process(DT)

func _worst_slip(seconds: float, each := Callable()) -> float:
	var worst := 0.0
	for frame in roundi(seconds / DT):
		if each.is_valid():
			each.call()
		barge._process(DT)
		for side: String in ["l", "r"]:
			worst = maxf(worst, _tip(side).distance_to(barge.grip_point(side)))
	return worst

func _torso(poses: FishingPoses, seconds: float) -> Vector3:
	var pose := {}
	for frame in roundi(seconds / DT):
		pose = poses.step(DT)
	return pose.get("torso", Vector3.ZERO)

func test_waiting_both_hands_are_on_the_rod_either_side_of_the_reel() -> void:
	_frames(0.5)
	var along := {}
	for side: String in ["l", "r"]:
		var on_rod: Vector3 = (barge.rod_mount.transform * barge.rod.transform).affine_inverse() * _tip(side)
		assert_float(Vector2(on_rod.x, on_rod.z).length()).override_failure_message(side).is_less(0.01)
		along[side] = on_rod.y
	assert_float(along.l).is_greater(BargeDressing.REEL_AT)
	assert_float(along.r).is_less(BargeDressing.REEL_AT)

func test_in_the_fight_the_right_hand_is_on_the_reels_handle() -> void:
	_frames(1.0, func() -> void: barge.strain(0.4, 0.0, DT, 1.0))
	var on_rod: Vector3 = (barge.rod_mount.transform * barge.rod.transform).affine_inverse() * _tip("r")
	var hub := Vector3(BargeDressing.REEL_HANDLE.x, BargeDressing.REEL_AT, 0)
	assert_float(on_rod.distance_to(hub)).is_equal_approx(FishingPoses.CRANK_RADIUS, 0.01)

func test_the_hands_stay_on_the_rod_through_every_beat() -> void:
	var beats := {
		"wind": func() -> void: barge.wind(1.0),
		"whip": func() -> void: pass,
		"hook": func() -> void: barge.strain(0.3, 0.0, DT),
		"fight right": func() -> void: barge.strain(1.0, 1.0, DT, 1.0),
		"fight left": func() -> void: barge.strain(0.8, -1.0, DT, 0.6),
	}
	for beat: String in beats:
		match beat:
			"whip":
				barge.whip()
			"hook":
				barge.set_hook()
		var slip := _worst_slip(1.0, beats[beat])
		assert_float(slip).override_failure_message("%s slipped %.3f m" % [beat, slip]).is_less(0.01)
	barge.hide_line()
	barge.lift_catch({"id": "x"}, 1.0)
	var landing := _worst_slip(1.6)
	assert_float(landing).override_failure_message("landing slipped %.3f m" % landing).is_less(0.01)

func test_winding_leans_back_and_turns_toward_the_rod_more_the_harder_the_cast() -> void:
	var half := FishingPoses.new()
	half.wind(0.5)
	var full := FishingPoses.new()
	full.wind(1.0)
	var half_torso := _torso(half, 1.0)
	var full_torso := _torso(full, 1.0)
	assert_float(half_torso.x).is_greater(0.0)
	assert_float(full_torso.x).is_greater(half_torso.x)
	assert_float(full_torso.y).is_less(half_torso.y)

func test_the_whip_throws_the_body_forward_past_rest_and_settles_back() -> void:
	var poses := FishingPoses.new()
	poses.wind(1.0)
	_torso(poses, 1.0)
	poses.whip()
	var furthest := 0.0
	for frame in roundi(0.3 / DT):
		furthest = minf(furthest, poses.step(DT).torso.x)
	assert_float(furthest).is_less(-0.1)
	assert_vector(_torso(poses, 1.0)).is_equal_approx(FishingPoses.WAIT_POSE.torso, Vector3.ONE * 0.01)
	assert_int(poses.beat).is_equal(FishingPoses.Beat.WAIT)

func test_the_strike_snaps_back_then_settles_into_the_fight() -> void:
	var poses := FishingPoses.new()
	poses.hook()
	var furthest := 0.0
	for frame in roundi(0.2 / DT):
		furthest = maxf(furthest, poses.step(DT).torso.x)
	assert_float(furthest).is_greater(0.15)
	poses.fight(0.0, 0.0, 0.0)
	_torso(poses, 0.5)
	assert_int(poses.beat).is_equal(FishingPoses.Beat.FIGHT)

func test_the_fight_leans_back_with_the_tension_and_over_toward_the_run() -> void:
	var slack := FishingPoses.new()
	slack.fight(0.1, 0.0, 0.0)
	var tight := FishingPoses.new()
	tight.fight(0.9, 0.0, 0.0)
	assert_float(_torso(tight, 1.0).x).is_greater(_torso(slack, 1.0).x + 0.1)
	var right := FishingPoses.new()
	right.fight(0.6, 1.0, 0.0)
	var left := FishingPoses.new()
	left.fight(0.6, -1.0, 0.0)
	assert_float(_torso(right, 1.0).z).is_less(0.0)
	assert_float(_torso(left, 1.0).z).is_greater(0.0)

func test_reeling_turns_the_crank_and_the_right_hand_goes_round_with_it() -> void:
	var points: Array[Vector3] = []
	_frames(0.6, func() -> void: barge.strain(0.4, 0.0, DT, 1.0))
	for frame in roundi(0.5 / DT):
		barge.strain(0.4, 0.0, DT, 1.0)
		barge._process(DT)
		points.append(_tip("r"))
	var spread := AABB(points[0], Vector3.ZERO)
	for p in points:
		spread = spread.expand(p)
	assert_float(spread.size.length()).is_greater(FishingPoses.CRANK_RADIUS)
	var idle := FishingPoses.new()
	idle.fight(0.4, 0.0, 0.0)
	_torso(idle, 1.0)
	assert_float(idle.crank).is_equal(0.0)

func test_the_landing_raises_the_rod_and_then_comes_back_to_waiting() -> void:
	barge.lift_catch({"id": "x"}, 1.0)
	var highest := Barge.ROD_REST
	for frame in roundi(1.6 / DT):
		barge._process(DT)
		highest = maxf(highest, barge.rod.rotation.x)
	assert_float(highest).is_greater(Barge.ROD_REST + 0.5)
	assert_int(barge.poses.beat).is_equal(FishingPoses.Beat.WAIT)

func test_waiting_on_the_float_the_fisher_glances_down_at_it_and_back() -> void:
	var poses := FishingPoses.new()
	poses.line_out = true
	var lowest := 0.0
	for frame in roundi(12.0 / DT):
		lowest = minf(lowest, poses.step(DT).head.x)
	assert_float(lowest).is_less(FishingPoses.WAIT_POSE.head.x - 0.15)
	var no_line := FishingPoses.new()
	var steady := 0.0
	for frame in roundi(12.0 / DT):
		steady = minf(steady, no_line.step(DT).head.x)
	assert_float(steady).is_equal_approx(FishingPoses.WAIT_POSE.head.x, 0.001)

func test_a_hitch_at_the_end_of_the_landing_still_puts_the_rod_back_at_rest() -> void:
	barge.lift_catch({"id": "x"}, 1.0)
	_frames(1.0)
	barge._process(1.0)
	assert_float(barge.rod.rotation.x).is_equal_approx(Barge.ROD_REST, 0.001)
