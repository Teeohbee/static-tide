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
	var calm: Array = _signs().map(func(s): return s.flicker)
	ward.apply_weather_look("storm")
	ward.apply_weather_look("drizzle")
	assert_array(_signs().map(func(s): return s.flicker)).is_equal(calm)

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
