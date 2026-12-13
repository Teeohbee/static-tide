extends GdUnitTestSuite
# The shape of a day: the day is roamed, dusk is the choice of tonight's site, the night is spent at that site,
# then rest. The clock runs through the day and holds at dusk until a night is started.

const SECONDS_PER_HOUR := GameState.SECONDS_PER_HOUR

func test_the_day_runs_from_seven_until_dusk() -> void:
	assert_int(Clock.phase(7.0, "")).is_equal(Clock.Phase.DAY)
	assert_int(Clock.phase(17.9, "")).is_equal(Clock.Phase.DAY)
	assert_int(Clock.phase(18.0, "")).is_equal(Clock.Phase.DUSK)

func test_a_night_is_under_way_once_a_site_is_chosen() -> void:
	assert_int(Clock.phase(21.0, "canal")).is_equal(Clock.Phase.NIGHT)
	assert_int(Clock.phase(2.0, "canal")).is_equal(Clock.Phase.NIGHT)

func test_late_hours_without_a_night_under_way_are_still_dusk() -> void:
	assert_int(Clock.phase(22.0, "")).is_equal(Clock.Phase.DUSK)
	assert_int(Clock.phase(3.0, "")).is_equal(Clock.Phase.DUSK)

func test_the_day_clock_runs() -> void:
	assert_float(Clock.advance(9.0, SECONDS_PER_HOUR * 2, Clock.Phase.DAY)).is_equal_approx(11.0, 0.001)

func test_the_day_clock_stops_at_dusk() -> void:
	assert_float(Clock.advance(17.5, SECONDS_PER_HOUR * 3, Clock.Phase.DAY)).is_equal(Clock.DUSK_START)

func test_dusk_holds_until_you_choose_a_site() -> void:
	assert_float(Clock.advance(18.0, SECONDS_PER_HOUR * 5, Clock.Phase.DUSK)).is_equal(18.0)

func test_the_night_runs_past_midnight() -> void:
	assert_float(Clock.advance(23.5, SECONDS_PER_HOUR, Clock.Phase.NIGHT)).is_equal_approx(0.5, 0.001)

func test_the_night_holds_before_dawn() -> void:
	assert_float(Clock.advance(4.5, SECONDS_PER_HOUR * 3, Clock.Phase.NIGHT)).is_equal(Clock.NIGHT_LAST)
	assert_float(Clock.advance(23.0, SECONDS_PER_HOUR * 10, Clock.Phase.NIGHT)).is_equal(Clock.NIGHT_LAST)

func test_resting_by_day_reaches_dusk_and_by_dusk_or_night_reaches_the_next_morning() -> void:
	assert_dict(Clock.rest_target(4, Clock.Phase.DAY)).is_equal({"hour": 18, "day": 4})
	assert_dict(Clock.rest_target(4, Clock.Phase.DUSK)).is_equal({"hour": 7, "day": 5})
	assert_dict(Clock.rest_target(4, Clock.Phase.NIGHT)).is_equal({"hour": 7, "day": 5})
	assert_dict(Clock.rest_target(4, Clock.Phase.NIGHT)).is_equal({"hour": 7, "day": 5})
