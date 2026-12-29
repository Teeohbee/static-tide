extends GameSuite
# Who has hold of what at sea: the tiller under way, the console's levers while hauling

const DT := 1.0 / 60.0

func _tug(engine := 0) -> HaulTug:
	GameState.upgrades = {"engine": engine}
	var out: NightOut = auto_free((load(NightOut.SCENE) as PackedScene).instantiate())
	add_child(out)
	out.process_mode = Node.PROCESS_MODE_DISABLED
	return out.barge

func _steer(tug: HaulTug, rudder: float, throttle: float, seconds := 1.0) -> void:
	for frame in roundi(seconds / DT):
		tug.drive(rudder, throttle, DT)
		tug._process(DT)

func _hand(tug: HaulTug, side: String) -> Vector3:
	return tug.fisher.transform * HarbourFigure.held_at(tug.fisher_figure, side)

func _faces(tug: HaulTug) -> Vector3:
	return tug.fisher.basis * Vector3.FORWARD

func test_under_way_they_face_ahead_with_a_hand_on_the_tiller_whatever_the_engine() -> void:
	for engine in Upgrades.max_level("engine") + 1:
		var tug := _tug(engine)
		for controls: Vector2 in [Vector2(0, 1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
			_steer(tug, controls.x, controls.y)
			var off := _hand(tug, "l").distance_to(tug.rhoda.tiller_grip().origin)
			assert_float(off).override_failure_message("engine %d, %s: %.3f m off" % [engine, controls, off]).is_less(0.03)
			assert_float(_faces(tug).dot(Vector3.FORWARD)).is_greater(0.99)

func test_the_motor_swings_against_the_turn_and_the_tiller_with_it() -> void:
	var tug := _tug(2)
	_steer(tug, 0.0, 1.0)
	var amidships := tug.rhoda.tiller_grip().origin.x
	var jet := tug.rhoda.part("thrust_1").position.x
	_steer(tug, 1.0, 1.0)
	assert_float(tug.rhoda.tiller_grip().origin.x).is_less(amidships - 0.05)
	assert_float(tug.rhoda.part("thrust_1").position.x).is_greater(jet + 0.03)

func test_they_step_over_to_the_levers_to_haul_and_back_again_after() -> void:
	var tug := _tug()
	_steer(tug, 0.0, 0.0)
	var at_the_tiller := tug.fisher.position
	tug.at_work = true
	_steer(tug, 0.0, 0.0)
	for i in 2:
		assert_float(_hand(tug, ["l", "r"][i]).distance_to(HaulTug.lever_at(tug.machine.levers, i))).is_less(0.03)
	assert_float(_faces(tug).dot(DeckKit.console().basis * Vector3.FORWARD)).is_greater(0.9)
	var hips := tug.fisher.position
	var grip := tug.rhoda.tiller_grip().origin
	assert_float(Vector2(grip.x - hips.x, grip.z - hips.z).length()).is_greater(0.4)
	tug.at_work = false
	_steer(tug, 0.0, 0.0)
	assert_vector(tug.fisher.position).is_equal_approx(at_the_tiller, Vector3.ONE * 0.001)
