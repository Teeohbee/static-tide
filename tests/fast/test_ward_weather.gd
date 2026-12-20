extends GameSuite
# The ward wears the day's weather: a storm you can see, a sea fog you can't see through

var ward: Ward

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward._start_game(true)

func _signs() -> Array:
	return ward.find_children("*", "NeonSign", true, false)

func test_a_storm_breaks_the_signs_rocks_the_barge_and_blows_the_rain_sideways() -> void:
	ward.apply_weather_look("storm")
	for sign: NeonSign in _signs():
		assert_int(sign.flicker).is_equal(NeonSign.Flicker.BROKEN)
	assert_float(ward.barge.bob_scale).is_equal(WeatherLook.LOOKS.storm.bob)
	var streaks: GPUParticles3D = ward.weather.get_node("Rain/Streaks")
	assert_float((streaks.process_material as ParticleProcessMaterial).direction.x).is_greater(0.2)

func test_the_signs_settle_back_when_the_storm_passes() -> void:
	var calm: Array = _signs().map(func(s: NeonSign) -> NeonSign.Flicker: return s.flicker)
	ward.apply_weather_look("storm")
	ward.apply_weather_look("drizzle")
	assert_array(_signs().map(func(s: NeonSign) -> NeonSign.Flicker: return s.flicker)).is_equal(calm)

func test_sea_fog_is_thicker_than_any_rain_and_nearly_dry() -> void:
	ward.apply_weather_look("downpour")
	var downpour_fog: float = ward.environment.volumetric_fog_density
	ward.apply_weather_look("fog")
	assert_float(ward.environment.volumetric_fog_density).is_greater(downpour_fog * 2.0)
	assert_float(ward.weather.get_node("Rain").intensity).is_less(0.15)

func test_lightning_lights_the_sky_and_the_water_for_two_frames() -> void:
	await get_tree().process_frame
	var sky: float = ward.environment.background_energy_multiplier
	var moon: float = ward.sun.light_energy
	ward.flash(1.0)
	await get_tree().process_frame
	assert_float(ward.environment.background_energy_multiplier).is_greater(sky * 2.0)
	assert_float(ward.sun.light_energy).is_greater(moon + 3.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(ward.environment.background_energy_multiplier).is_equal(sky)
	assert_float(ward.sun.light_energy).is_equal_approx(moon, 0.01)

func test_a_clear_night_thins_the_clouds_shows_the_stars_and_stops_the_rain() -> void:
	GameState.hour = 23.0
	ward.apply_weather_look("clear")
	var sky := ward.environment.sky.sky_material as ShaderMaterial
	assert_float(sky.get_shader_parameter("cloud_cover")).is_less(0.5)
	assert_float(sky.get_shader_parameter("stars")).is_greater(0.5)
	assert_float(ward.weather.get_node("Rain").intensity).is_equal(0.0)
	assert_float(Ambience.rain).is_equal(0.0)
	for db: float in Ambience.rain_targets_db().values():
		assert_float(db).is_equal(RainMix.SILENT_DB)

func test_the_sky_goes_back_to_cloud_when_the_rain_returns() -> void:
	ward.apply_weather_look("clear")
	ward.apply_weather_look("drizzle")
	var sky := ward.environment.sky.sky_material as ShaderMaterial
	assert_float(sky.get_shader_parameter("cloud_cover")).is_equal(1.0)
	assert_float(sky.get_shader_parameter("stars")).is_equal(0.0)

func test_a_clear_day_lights_the_ward_brighter_than_an_overcast_one() -> void:
	GameState.hour = 12.0
	ward.apply_weather_look("drizzle")
	var overcast: float = ward.sun.light_energy
	ward.apply_weather_look("clear")
	assert_float(ward.sun.light_energy).is_greater(overcast)

func test_low_mist_thickens_in_sea_fog_and_clears_by_day() -> void:
	GameState.hour = 21.0
	ward._apply_time_of_day(true)
	ward.apply_weather_look("downpour")
	var rain := ward.environment.fog_density
	ward.apply_weather_look("fog")
	assert_float(ward.environment.fog_density).is_greater(rain)
	assert_float(ward.environment.fog_height).is_between(0.0, 3.0)
	assert_float(ward.environment.fog_height_density).is_greater(0.0)
	GameState.hour = 13.0
	ward._apply_time_of_day(true)
	assert_float(ward.environment.fog_height_density).is_zero()
	assert_float(ward.environment.fog_density).is_equal_approx(0.01, 0.00001)
