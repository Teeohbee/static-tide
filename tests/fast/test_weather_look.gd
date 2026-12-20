extends GdUnitTestSuite
# Each day's weather looks like itself: how much rain, how long the streaks, the fog, the wind, the signs

func test_every_weather_has_a_look() -> void:
	for weather: String in Calendar.WEATHERS:
		assert_bool(WeatherLook.LOOKS.has(weather)).override_failure_message(weather).is_true()

func test_no_two_weathers_look_the_same() -> void:
	var seen := {}
	for weather: String in Calendar.WEATHERS:
		var look: Dictionary = WeatherLook.LOOKS[weather]
		var key := str([look.streaks, look.streak_length, look.fog, look.wind, look.flicker])
		assert_bool(seen.has(key)).override_failure_message("%s looks like %s" % [weather, seen.get(key)]).is_false()
		seen[key] = weather

func test_a_downpour_has_more_and_longer_streaks_than_a_drizzle() -> void:
	assert_float(WeatherLook.LOOKS.downpour.streaks).is_greater(WeatherLook.LOOKS.drizzle.streaks * 1.5)
	assert_float(WeatherLook.LOOKS.downpour.streak_length).is_greater(WeatherLook.LOOKS.drizzle.streak_length)

func test_a_storm_blows_the_rain_sideways_breaks_the_signs_and_rocks_the_barge() -> void:
	var storm: Dictionary = WeatherLook.LOOKS.storm
	for weather: String in ["drizzle", "downpour", "fog"]:
		assert_float(storm.wind.length()).is_greater(WeatherLook.LOOKS[weather].wind.length() * 2.0)
		assert_float(storm.bob).is_greater(WeatherLook.LOOKS[weather].bob)
	assert_int(storm.flicker).is_equal(NeonSign.Flicker.BROKEN)

func test_sea_fog_is_thick_and_nearly_dry() -> void:
	var fog: Dictionary = WeatherLook.LOOKS.fog
	for weather: String in ["drizzle", "downpour", "storm"]:
		assert_float(fog.fog).is_greater(WeatherLook.LOOKS[weather].fog * 2.0)
		assert_float(fog.streaks).is_less(WeatherLook.LOOKS[weather].streaks)
	assert_float(fog.streaks).is_less(0.15)

func test_the_streaks_lean_with_the_wind() -> void:
	var still := WeatherLook.fall_velocity(Vector3.ZERO)
	var blown := WeatherLook.fall_velocity(WeatherLook.LOOKS.storm.wind)
	assert_float(still.x).is_equal(0.0)
	assert_float(blown.x).is_greater(still.x)
	assert_float(blown.y).is_equal(still.y)

func test_every_weather_has_a_sky() -> void:
	for weather: String in Calendar.WEATHERS:
		assert_bool(WeatherLook.SKIES.has(weather)).override_failure_message(weather).is_true()

func test_rain_comes_under_cloud_and_a_clear_night_shows_stars() -> void:
	for weather: String in ["drizzle", "downpour", "fog", "storm"]:
		assert_float(WeatherLook.SKIES[weather].clouds).is_equal(1.0)
		assert_float(WeatherLook.SKIES[weather].stars).is_equal(0.0)
	assert_float(WeatherLook.SKIES.clear.clouds).is_less(0.5)
	assert_float(WeatherLook.SKIES.clear.stars).is_equal(1.0)
	assert_float(WeatherLook.LOOKS.clear.streaks).is_equal(0.0)

func test_a_clear_day_has_a_brighter_sun_and_a_bluer_sky_than_overcast() -> void:
	var clear: Dictionary = WeatherLook.SKIES.clear
	assert_float(clear.sun_energy).is_greater(WeatherLook.OVERCAST.sun_energy)
	assert_float((clear.zenith as Color).b - (clear.zenith as Color).r).is_greater(0.3)

func test_an_amber_sky_has_a_longer_warmer_dusk() -> void:
	var sunset: Dictionary = WeatherLook.SKIES.sunset
	assert_float(sunset.dusk_hours).is_greater(WeatherLook.SKIES.clear.dusk_hours)
	assert_float(sunset.dusk_amount).is_greater(WeatherLook.SKIES.clear.dusk_amount)
	assert_float((sunset.dusk_sun as Color).r - (sunset.dusk_sun as Color).b).is_greater(0.5)
