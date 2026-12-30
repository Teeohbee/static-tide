extends GdUnitTestSuite
# When a storm's lightning strikes and when its thunder arrives

const STEP := 0.1

func _play(clock: ThunderClock, seconds: float, storming: bool) -> Array:
	var heard := []
	var t := 0.0
	while t < seconds:
		t += STEP
		for event: Dictionary in clock.advance(STEP, storming):
			heard.append(event.merged({"at": t}))
	return heard

func test_a_storm_thunders_within_its_first_minute() -> void:
	for seed in 20:
		var thunder := _play(ThunderClock.new(seed), 60.0, true).filter(func(e: Dictionary) -> bool: return e.kind == "thunder")
		assert_array(thunder).override_failure_message("seed %d" % seed).is_not_empty()

func test_rain_without_a_storm_never_thunders() -> void:
	assert_array(_play(ThunderClock.new(1), 600.0, false)).is_empty()

func test_the_thunder_follows_its_flash_by_the_strikes_distance() -> void:
	var events := _play(ThunderClock.new(7), 60.0, true)
	var flash: Dictionary = events.filter(func(e: Dictionary) -> bool: return e.kind == "flash")[0]
	var thunder: Dictionary = events.filter(func(e: Dictionary) -> bool: return e.kind == "thunder")[0]
	var expected_delay: float = flash.distance / ThunderClock.SPEED_OF_SOUND
	assert_float(thunder.at - flash.at).is_equal_approx(expected_delay, STEP * 1.5)
	assert_float(thunder.closeness).is_equal(flash.closeness)

func test_what_was_still_to_be_heard_goes_with_the_storm() -> void:
	var clock := ThunderClock.new(2)
	while clock.advance(0.1, true).is_empty():
		pass
	clock.clear()
	assert_array(_play(clock, 60.0, false)).is_empty()

func test_strikes_leave_room_between_them() -> void:
	var flashes := _play(ThunderClock.new(3), 600.0, true).filter(func(e: Dictionary) -> bool: return e.kind == "flash")
	assert_int(flashes.size()).is_greater(5)
	for i in range(1, flashes.size()):
		assert_float(flashes[i].at - flashes[i - 1].at).is_greater_equal(ThunderClock.GAP.x - STEP)

func test_a_near_strike_is_closer_than_a_far_one() -> void:
	var flashes := _play(ThunderClock.new(5), 600.0, true).filter(func(e: Dictionary) -> bool: return e.kind == "flash")
	for flash: Dictionary in flashes:
		assert_float(flash.closeness).is_between(0.0, 1.0)
		var nearer: Array = flashes.filter(func(e: Dictionary) -> bool: return e.distance < flash.distance)
		for other: Dictionary in nearer:
			assert_float(other.closeness).is_greater(flash.closeness)
