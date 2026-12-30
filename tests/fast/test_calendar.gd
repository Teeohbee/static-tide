extends GdUnitTestSuite
# Seasons, the date and the weather.

func test_seasons_turn_every_week_and_wrap_into_a_new_year() -> void:
	assert_str(Calendar.season(1)).is_equal("bloom")
	assert_str(Calendar.season(7)).is_equal("bloom")
	assert_str(Calendar.season(8)).is_equal("typhoon")
	assert_str(Calendar.season(22)).is_equal("sleet")
	assert_str(Calendar.season(29)).is_equal("bloom")
	assert_int(Calendar.year(28)).is_equal(1)
	assert_int(Calendar.year(29)).is_equal(2)
	assert_int(Calendar.day_of_season(9)).is_equal(2)
	assert_str(Calendar.date_text(9)).is_equal("Typhoon 2")

func test_the_weather_is_fixed_for_a_day_and_fits_the_season() -> void:
	for day in range(Calendar.FIRST_DAYS.size() + 1, 120):
		var w := Calendar.weather(day)
		assert_str(Calendar.weather(day)).is_equal(w)
		assert_int(Calendar.WEATHER_ODDS[Calendar.season(day)][w]).is_greater(0)

func test_a_new_game_opens_on_a_drizzle_with_a_storm_on_the_third_night() -> void:
	assert_array(range(1, 6).map(Calendar.weather)).is_equal(["drizzle", "clear", "storm", "sunset", "downpour"])

func test_the_odds_decide_from_the_sixth_day_as_they_always_have() -> void:
	assert_array(range(6, 13).map(Calendar.weather)).is_equal(["sunset", "drizzle", "clear", "sunset", "clear", "clear", "clear"])

func test_every_weather_turns_up_over_a_few_years() -> void:
	var seen := {}
	for day in range(1, 120):
		seen[Calendar.weather(day)] = true
	for w: String in Calendar.WEATHERS:
		assert_bool(seen.has(w)).override_failure_message(w).is_true()

func test_the_last_day_of_a_season_is_lantern_night() -> void:
	assert_bool(Calendar.is_festival(7)).is_true()
	assert_bool(Calendar.is_festival(8)).is_false()
	assert_bool(Calendar.is_festival(14)).is_true()

func test_each_seasons_odds_sum_to_one() -> void:
	for season: String in Calendar.SEASONS:
		var total := 0.0
		for w: String in Calendar.WEATHERS:
			total += Calendar.odds(season)[w]
		assert_float(total).override_failure_message(season).is_equal_approx(1.0, 0.0001)

func test_clear_skies_are_the_commonest_weather_in_summer() -> void:
	var summer := Calendar.odds("typhoon")
	for w: String in Calendar.WEATHERS:
		if w != "clear":
			assert_float(summer.clear).override_failure_message(w).is_greater(summer[w])

func test_clear_skies_and_sunsets_are_dry() -> void:
	assert_float(Calendar.RAIN.clear).is_equal(0.0)
	assert_float(Calendar.RAIN.sunset).is_equal(0.0)
