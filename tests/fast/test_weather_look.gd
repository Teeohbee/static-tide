extends GdUnitTestSuite
# Each day's weather looks like itself: how much rain, how long the streaks, the fog, the wind, the signs

func test_every_weather_has_a_look() -> void:
	for weather in Calendar.WEATHERS:
		assert_bool(WeatherLook.LOOKS.has(weather)).override_failure_message(weather).is_true()

func test_no_two_weathers_look_the_same() -> void:
	var seen := {}
	for weather in Calendar.WEATHERS:
		var look: Dictionary = WeatherLook.LOOKS[weather]
		var key := str([look.streaks, look.streak_length, look.fog, look.wind, look.flicker])
		assert_bool(seen.has(key)).override_failure_message("%s looks like %s" % [weather, seen.get(key)]).is_false()
		seen[key] = weather

func test_a_downpour_has_more_and_longer_streaks_than_a_drizzle() -> void:
	assert_float(WeatherLook.LOOKS.downpour.streaks).is_greater(WeatherLook.LOOKS.drizzle.streaks * 1.5)
	assert_float(WeatherLook.LOOKS.downpour.streak_length).is_greater(WeatherLook.LOOKS.drizzle.streak_length)

func test_a_storm_blows_the_rain_sideways_breaks_the_signs_and_rocks_the_barge() -> void:
	var storm: Dictionary = WeatherLook.LOOKS.storm
	for weather in ["drizzle", "downpour", "fog"]:
		assert_float(storm.wind.length()).is_greater(WeatherLook.LOOKS[weather].wind.length() * 2.0)
		assert_float(storm.bob).is_greater(WeatherLook.LOOKS[weather].bob)
	assert_int(storm.flicker).is_equal(NeonSign.Flicker.BROKEN)

func test_sea_fog_is_thick_and_nearly_dry() -> void:
	var fog: Dictionary = WeatherLook.LOOKS.fog
	for weather in ["drizzle", "downpour", "storm"]:
		assert_float(fog.fog).is_greater(WeatherLook.LOOKS[weather].fog * 2.0)
		assert_float(fog.streaks).is_less(WeatherLook.LOOKS[weather].streaks)
	assert_float(fog.streaks).is_less(0.15)

func test_the_streaks_lean_with_the_wind() -> void:
	var still := WeatherLook.fall_velocity(Vector3.ZERO)
	var blown := WeatherLook.fall_velocity(WeatherLook.LOOKS.storm.wind)
	assert_float(still.x).is_equal(0.0)
	assert_float(blown.x).is_greater(still.x)
	assert_float(blown.y).is_equal(still.y)
