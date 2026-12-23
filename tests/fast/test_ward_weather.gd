extends GameSuite
# The ward wears the day's weather: a storm you can see, a sea fog you can't see through

var ward: Ward

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward._start_game(true)

func test_the_days_weather_sets_the_rain() -> void:
	GameState.day = 1
	ward._apply_weather()
	assert_float(ward.look.rain).is_equal(Calendar.RAIN["drizzle"])

func test_a_storm_rocks_the_barge_and_passes() -> void:
	ward.apply_weather_look("storm")
	assert_float(ward.barge.bob_scale).is_equal(WeatherLook.LOOKS.storm.bob)
	assert_float(ward.look.rain).is_equal(Calendar.RAIN["storm"])
	ward.apply_weather_look("drizzle")
	assert_float(ward.barge.bob_scale).is_equal(WeatherLook.LOOKS.drizzle.bob)

func test_a_storm_slants_the_rain_and_breaks_the_signs_until_it_passes() -> void:
	ward.apply_weather_look("drizzle")
	var calm := ward.look.slant
	assert_bool(ward.look.broken_signs).is_false()
	ward.apply_weather_look("storm")
	assert_float(ward.look.slant).is_greater(calm + 0.2)
	assert_bool(ward.look.broken_signs).is_true()
	ward.apply_weather_look("drizzle")
	assert_float(ward.look.slant).is_equal(calm)
	assert_bool(ward.look.broken_signs).is_false()

func test_the_drawn_sky_follows_the_weather() -> void:
	GameState.hour = 13.0
	ward._apply_time_of_day(true)
	ward.apply_weather_look("drizzle")
	await get_tree().process_frame
	var overcast := ward.look.state.zenith
	ward.apply_weather_look("clear")
	await get_tree().process_frame
	assert_float(ward.look.state.zenith.b).is_greater(overcast.b)
	assert_float(ward.look.sky.stars).is_equal(1.0)
	ward.apply_weather_look("drizzle")
	await get_tree().process_frame
	assert_that(ward.look.state.zenith).is_equal(overcast)

func test_only_sea_fog_brings_the_mist_down_and_it_is_nearly_dry() -> void:
	ward.apply_weather_look("downpour")
	var downpour := ward.look.mist
	ward.apply_weather_look("fog")
	assert_float(ward.look.mist).is_greater(downpour * 2.0)
	assert_float(ward.look.rain).is_less(Calendar.RAIN["drizzle"])

func test_lightning_lights_the_ward_for_two_frames() -> void:
	await get_tree().process_frame
	ward.flash(1.0)
	await get_tree().process_frame
	assert_float(ward.look.flash).is_greater(0.5)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(ward.look.flash).is_zero()

func test_a_clear_night_stops_the_rain() -> void:
	GameState.hour = 23.0
	ward.apply_weather_look("clear")
	assert_float(ward.look.rain).is_zero()
	assert_float(Ambience.rain).is_equal(0.0)
	for db: float in Ambience.rain_targets_db().values():
		assert_float(db).is_equal(RainMix.SILENT_DB)
