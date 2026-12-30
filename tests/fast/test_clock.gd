extends GdUnitTestSuite

func test_the_day_runs_from_seven_until_dusk() -> void:
	assert_int(Clock.phase(7.0)).is_equal(Clock.Phase.DAY)
	assert_int(Clock.phase(17.9)).is_equal(Clock.Phase.DAY)
	assert_int(Clock.phase(18.0)).is_equal(Clock.Phase.DUSK)

func test_late_hours_are_still_dusk() -> void:
	assert_int(Clock.phase(22.0)).is_equal(Clock.Phase.DUSK)
	assert_int(Clock.phase(3.0)).is_equal(Clock.Phase.DUSK)

func test_resting_by_day_reaches_dusk_and_at_dusk_the_next_morning() -> void:
	assert_dict(Clock.rest_target(4, Clock.Phase.DAY)).is_equal({"hour": 18, "day": 4})
	assert_dict(Clock.rest_target(4, Clock.Phase.DUSK)).is_equal({"hour": 7, "day": 5})
