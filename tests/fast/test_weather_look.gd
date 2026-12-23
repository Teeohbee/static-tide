extends GdUnitTestSuite
# Each day's weather looks like itself: how much rain, the fog, the wind, the signs, the sky

func test_every_weather_has_a_look() -> void:
	for weather: String in Calendar.WEATHERS:
		assert_bool(WeatherLook.LOOKS.has(weather)).override_failure_message(weather).is_true()

func test_no_two_weathers_look_the_same() -> void:
	var seen := {}
	for weather: String in Calendar.WEATHERS:
		var key := str([Calendar.RAIN[weather], WeatherLook.LOOKS[weather], WeatherLook.sky(weather)])
		assert_bool(seen.has(key)).override_failure_message("%s looks like %s" % [weather, seen.get(key)]).is_false()
		seen[key] = weather

func test_a_downpour_has_longer_streaks_than_a_drizzle() -> void:
	assert_float(WeatherLook.LOOKS.downpour.streak_length).is_greater(WeatherLook.LOOKS.drizzle.streak_length)

func test_a_storm_blows_the_rain_sideways_breaks_the_signs_and_rocks_the_barge() -> void:
	var storm: Dictionary = WeatherLook.LOOKS.storm
	for weather: String in Calendar.WEATHERS:
		if weather == "storm":
			continue
		assert_float(WeatherLook.slant(storm.wind)).is_greater(WeatherLook.slant(WeatherLook.LOOKS[weather].wind) * 2.0)
		assert_float(storm.bob).is_greater(WeatherLook.LOOKS[weather].bob)
		assert_bool(WeatherLook.LOOKS[weather].broken_signs).is_false()
	assert_bool(storm.broken_signs).is_true()

func test_sea_fog_is_the_thickest() -> void:
	for weather: String in ["drizzle", "downpour", "storm"]:
		assert_float(WeatherLook.LOOKS.fog.fog).is_greater(WeatherLook.LOOKS[weather].fog * 2.0)

func test_the_streaks_lean_with_the_wind() -> void:
	assert_float(WeatherLook.slant(Vector3.ZERO)).is_zero()
	assert_float(WeatherLook.slant(Vector3(WeatherLook.FALL_SPEED, 0, 0))).is_equal_approx(1.0, 0.001)

func test_a_sky_only_changes_what_overcast_has() -> void:
	for weather: String in Calendar.WEATHERS:
		assert_array(WeatherLook.sky(weather).keys()).override_failure_message(weather).is_equal(WeatherLook.OVERCAST.keys())

func test_rain_comes_under_cloud_and_a_clear_night_shows_stars() -> void:
	for weather: String in ["drizzle", "downpour", "fog", "storm"]:
		assert_float(WeatherLook.sky(weather).clouds).is_equal(1.0)
		assert_float(WeatherLook.sky(weather).stars).is_zero()
	assert_float(WeatherLook.sky("clear").clouds).is_less(0.5)
	assert_float(WeatherLook.sky("clear").stars).is_equal(1.0)

func test_a_clear_day_has_a_brighter_sun_and_a_bluer_sky_than_overcast() -> void:
	var clear := _at(13.0, "clear")
	var overcast := WardHour.at(13.0, 0.0)
	assert_float(clear.sunlight.get_luminance()).is_greater(overcast.sunlight.get_luminance())
	assert_float(clear.zenith.b - clear.zenith.r).is_greater(overcast.zenith.b - overcast.zenith.r + 0.2)

func test_an_amber_sky_has_a_longer_warmer_dusk() -> void:
	for h: float in [17.8, 19.25, 20.4]:
		var amber := _at(h, "sunset").horizon
		var clear := _at(h, "clear").horizon
		assert_float(amber.r - amber.b).override_failure_message(str(h)).is_greater(clear.r - clear.b)

func test_a_storm_darkens_the_ward_by_day_and_by_night() -> void:
	for h: float in [13.0, 23.0]:
		assert_float(_at(h, "storm").light_up.get_luminance()).is_less(_at(h, "downpour").light_up.get_luminance() * 0.9)

func test_sea_fog_fades_the_sky_into_its_horizon() -> void:
	assert_float(_between(_at(13.0, "fog"))).is_less(_between(_at(13.0, "drizzle")) * 0.5)

func _at(hour: float, weather: String) -> WardHour:
	return WardHour.at(hour, Calendar.RAIN[weather], WeatherLook.sky(weather))

func _between(state: WardHour) -> float:
	var gap := state.zenith - state.horizon
	return absf(gap.r) + absf(gap.g) + absf(gap.b)
