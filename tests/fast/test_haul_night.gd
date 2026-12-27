extends GdUnitTestSuite

const OUT := Vector2(-300, 0)

func _places() -> Array[Vector2]:
	var places: Array[Vector2] = []
	for i in HaulNight.THINGS:
		places.append(Vector2(-100.0 - i * 50.0, 0))
	return places

func _tonight() -> Array[Dictionary]:
	var tonight: Array[Dictionary] = []
	tonight.assign(SalvageThing.records().slice(0, HaulNight.THINGS))
	return tonight

func _night() -> HaulNight:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	return HaulNight.new(rng, _places(), _tonight())

func _bring_aboard(night: HaulNight, condition := 1.0) -> void:
	var at := night.lying[0].at
	night.begin(at)
	night.current.haul.condition = condition
	night.land()
	night.stow(at)

func _fill(night: HaulNight) -> void:
	for i in HaulNight.HOLD:
		_bring_aboard(night)

func test_eight_different_things_lie_in_eight_places() -> void:
	var names := {}
	var places := {}
	for it in _night().lying:
		names[it.thing.name] = true
		places[it.at] = true
	assert_int(names.size()).is_equal(8)
	assert_int(places.size()).is_equal(8)

func test_you_can_hook_only_what_you_have_stopped_beside() -> void:
	var night := _night()
	var by := night.lying[2].at + Vector2(0, 5)
	assert_bool(night.can_hook(by, 0.5)).is_true()
	assert_bool(night.can_hook(by, 4.0)).is_false()
	assert_bool(night.can_hook(night.lying[2].at + Vector2(0, 20), 0.5)).is_false()

func test_a_thing_you_leave_is_still_there_with_its_dents() -> void:
	var night := _night()
	var at := night.lying[0].at
	night.begin(at)
	night.current.haul.condition = 0.6
	night.leave()
	assert_int(night.stage).is_equal(HaulNight.Stage.SAILING)
	assert_int(night.lying.size()).is_equal(8)
	night.begin(at)
	assert_float(night.current.haul.condition).is_equal(0.6)

func test_you_cannot_leave_with_something_on_the_hook() -> void:
	var night := _night()
	night.begin(night.lying[0].at)
	night.current.haul.step(0.1, true, 0.0)
	night.leave()
	assert_int(night.stage).is_equal(HaulNight.Stage.HAULING)

func test_what_is_stowed_is_gone_from_the_water_and_in_the_hold() -> void:
	var night := _night()
	var worth := night.lying[0].thing.worth
	_bring_aboard(night, 0.5)
	assert_int(night.lying.size()).is_equal(7)
	assert_int(night.results[0].fetched).is_equal(roundi(worth * 0.5))

func test_a_full_hold_takes_no_more_and_starts_the_dawn() -> void:
	var night := _night()
	night.sail_to(OUT)
	for i in HaulNight.HOLD - 1:
		_bring_aboard(night)
	assert_bool(night.is_homeward).is_false()
	_bring_aboard(night)
	assert_bool(night.is_homeward).is_true()
	assert_bool(night.can_hook(night.lying[0].at, 0.0)).is_false()

func test_turning_back_early_starts_the_dawn_but_nosing_about_does_not() -> void:
	var night := _night()
	night.sail_to(OUT)
	night.sail_to(OUT * 0.7)
	assert_bool(night.is_homeward).is_false()
	night.sail_to(OUT * 0.4)
	assert_bool(night.is_homeward).is_true()

func test_day_breaks_all_the_way_home_and_never_goes_back() -> void:
	var night := _night()
	night.sail_to(OUT)
	_fill(night)
	night.sail_to(OUT)
	assert_float(night.daybreak()).is_less(0.2)
	night.sail_to(OUT * 0.3)
	var by_then := night.daybreak()
	assert_float(by_then).is_greater(0.6)
	night.sail_to(OUT * 0.6)
	assert_float(night.daybreak()).is_equal(by_then)
	night.sail_to(Vector2.ZERO)
	assert_float(night.daybreak()).is_equal(1.0)

func test_it_gets_dark_with_distance_or_with_things_aboard() -> void:
	var night := _night()
	assert_float(night.darkness()).is_equal(0.0)
	night.sail_to(OUT)
	assert_float(night.darkness()).is_equal(1.0)
	var close := _night()
	_fill(close)
	assert_float(close.darkness()).is_equal(1.0)

func test_home_counts_only_after_leaving_it_and_stopped() -> void:
	var night := _night()
	assert_bool(night.can_tie_up(Vector2.ZERO, 0.0)).is_false()
	night.sail_to(Vector2(-60, 0))
	assert_bool(night.can_tie_up(Vector2(-60, 0), 0.0)).is_false()
	assert_bool(night.can_tie_up(Vector2(5, 0), 5.0)).is_false()
	assert_bool(night.can_tie_up(Vector2(5, 0), 0.5)).is_true()
	night.tie_up()
	assert_int(night.stage).is_equal(HaulNight.Stage.HOME)

func test_a_lettered_sign_never_comes_up_backwards() -> void:
	var record := Treasures.record("open_sign")
	var right_way := SalvageThing.new(record)
	var tonight: Array[Dictionary] = []
	for i in HaulNight.THINGS:
		tonight.append(record)
	for the_seed in 6:
		var rng := RandomNumberGenerator.new()
		rng.seed = the_seed
		for it in HaulNight.new(rng, _places(), tonight).lying:
			assert_array(it.thing.outlines).is_equal(right_way.outlines)

func test_a_bigger_hold_takes_more_before_its_full() -> void:
	var night := _night()
	night.hold = 6
	for i in 6:
		assert_bool(night.is_full()).is_false()
		night.results.append({})
	assert_bool(night.is_full()).is_true()
