extends GameSuite
# Tying up and boarding, played out (Phase H2): the glide into the mooring, the gangplank walk, and skipping either.

var runner: GdUnitSceneRunner
var ward: Ward

func before_test() -> void:
	super()
	runner = scene_runner("res://world/ward.tscn")
	ward = runner.scene()

func _press(action: String) -> void:
	runner.simulate_action_press(action)
	await runner.simulate_frames(2)
	runner.simulate_action_release(action)
	await runner.simulate_frames(2)

func _seconds(s: float) -> void:
	await runner.simulate_frames(int(s * 60.0))

func _start_off_the_jetty() -> void:
	ward._start_game(true)
	ward.barge.position = WardPlaces.DOCKS.jetty.barge + Vector3(1.5, 0, 0.8)
	ward.barge.heading = 0.6
	await runner.simulate_frames(1)

func _assert_tied_up_at_the_jetty() -> void:
	var d: Dictionary = WardPlaces.DOCKS.jetty
	assert_int(ward.mode).is_equal(Ward.Mode.WALK)
	assert_vector(ward.barge.position).is_equal(d.barge)
	assert_float(ward.barge.heading).is_equal_approx(DockingPath.way_round(0.6, d.heading), 0.001)
	assert_bool(ward.barge.can_move).is_false()
	assert_bool(ward.shore.gangplank.visible).is_true()
	assert_float(ward.walker.position.distance_to(ward.shore.plank_foot)).is_less(0.05)
	assert_str(ward.hud.place_name).is_equal(d.name)

func test_the_path_starts_at_the_barge_and_ends_at_the_mooring_without_jumps() -> void:
	var from := Vector3(3, 0, 1)
	var to := Vector3(0, 0, 0)
	for heading: float in [0.0, PI / 2, PI, -2.5]:
		var start := DockingPath.pose(from, heading, to, 0.3, 0.0)
		var end := DockingPath.pose(from, heading, to, 0.3, 1.0)
		assert_vector(start.position).is_equal_approx(from, Vector3.ONE * 0.001)
		assert_float(start.heading).is_equal_approx(heading, 0.001)
		assert_vector(end.position).is_equal_approx(to, Vector3.ONE * 0.001)
		assert_float(absf(angle_difference(end.heading, 0.3))).is_less(0.001)
		var last: Vector3 = start.position
		for i in range(1, 61):
			var p: Vector3 = DockingPath.pose(from, heading, to, 0.3, i / 60.0).position
			assert_float(p.distance_to(last)).is_less(0.25)
			last = p

func test_going_ashore_glides_in_bumps_and_walks_down_the_gangplank() -> void:
	await _start_off_the_jetty()
	Haptics.history.clear()
	await _press("act")
	assert_int(ward.mode).is_equal(Ward.Mode.DOCK)
	assert_bool(ward.fx.is_busy()).is_false()
	await _seconds(0.5)
	var d: Dictionary = WardPlaces.DOCKS.jetty
	var halfway := ward.barge.position.distance_to(d.barge)
	assert_float(halfway).is_greater(0.05)
	assert_float(halfway).is_less(Vector3(1.5, 0, 0.8).length())
	await _seconds(ward.docking.glide_seconds - 0.4)
	assert_array(Haptics.history).contains(["dock"])
	assert_int(ward.mode).is_equal(Ward.Mode.DOCK)  # On the gangplank
	assert_bool(ward.walker.visible).is_true()
	await _seconds(1.1)
	_assert_tied_up_at_the_jetty()

func test_docking_from_anywhere_in_reach_lands_at_the_mooring_lying_the_nearer_way_round() -> void:
	for dock: String in WardPlaces.DOCKS:
		var d: Dictionary = WardPlaces.DOCKS[dock]
		for eighth in 8:
			var from: Vector3 = d.barge + Vector3(sin(eighth * TAU / 8.0), 0, cos(eighth * TAU / 8.0)) * (Ashore.DOCK_RADIUS - 0.3)
			if WardPlaces.hull_clearance(from, eighth * 0.8) < 0.0:
				continue
			var lies := DockingPath.way_round(eighth * 0.8, d.heading)
			var swing := DockingPath.clear_swing(from, eighth * 0.8, d.barge, lies)
			assert_float(absf(angle_difference(eighth * 0.8, lies))).is_less_equal(PI / 2 + 0.01)
			for i in 21:
				var at := DockingPath.pose(from, eighth * 0.8, d.barge, lies, i / 20.0, swing)
				assert_float(WardPlaces.hull_clearance(at.position, at.heading)).override_failure_message("%s from %s at %d/20" % [dock, from, i]).is_greater(-0.6)

func test_the_moorings_have_room_for_the_hull() -> void:
	for dock: String in WardPlaces.DOCKS:
		var d: Dictionary = WardPlaces.DOCKS[dock]
		assert_float(WardPlaces.hull_clearance(d.barge, d.heading)).override_failure_message(dock).is_greater(-0.05)

func test_skipping_lands_the_same_state_and_only_after_the_first_moment() -> void:
	await _start_off_the_jetty()
	await _press("act")
	await _press("act")  # Too soon: ignored
	assert_int(ward.mode).is_equal(Ward.Mode.DOCK)
	await _seconds(DockMode.SKIP_AFTER)
	assert_array(ward.hud.prompt_bar.prompts[0]).is_equal(["A", "Skip"])
	await _press("act")
	_assert_tied_up_at_the_jetty()

func test_boarding_walks_back_up_the_gangplank_and_frees_the_barge() -> void:
	await _start_off_the_jetty()
	ward.shore.go("jetty")
	await _press("act")
	assert_int(ward.mode).is_equal(Ward.Mode.DOCK)
	await _seconds(0.5)
	var walked := ward.walker.position.distance_to(ward.shore.plank_foot)
	assert_float(walked).is_greater(0.2)
	await _seconds(0.7)
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(ward.barge.can_move).is_true()
	assert_bool(ward.barge.fisher.visible).is_true()
	assert_bool(ward.walker.visible).is_false()

func test_skipping_the_boarding_lands_aboard() -> void:
	await _start_off_the_jetty()
	ward.shore.go("jetty")
	await _press("act")
	await _seconds(DockMode.SKIP_AFTER)
	await _press("act")
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(ward.barge.can_move).is_true()
	assert_bool(ward.shore.gangplank.visible).is_false()
