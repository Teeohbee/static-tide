extends GameSuite
# The signs come on down the canal as the clock passes six in the evening

var ward: Ward

func before_test() -> void:
	super()
	Audio.clear_cue_history()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward._start_game(true)
	GameState.hour = 17.99
	ward._apply_time_of_day(true)
	await get_tree().process_frame

func _signs() -> Array:
	return ward.find_children("*", "NeonSign", true, false)

func test_passing_six_lights_the_signs_in_a_wave_with_a_buzz() -> void:
	var unlit: float = _signs()[0].dim
	GameState.hour = 18.01
	await get_tree().process_frame
	assert_bool(ward.dusk_wave_running()).is_true()
	assert_array(Audio.cue_history).contains(["neon_buzz"])
	var lit_early := _signs().filter(func(s: NeonSign) -> bool: return s.dim > unlit + 0.2).size()
	assert_int(lit_early).is_less(_signs().size())
	for frame in int((DuskWave.SECONDS + 1.0) * 60):
		await get_tree().process_frame
	assert_bool(ward.dusk_wave_running()).is_false()
	for sign: NeonSign in _signs():
		assert_float(sign.dim).is_greater(unlit + 0.2)

func test_loading_into_the_evening_has_the_signs_already_lit_and_no_wave() -> void:
	GameState.hour = 19.0
	ward._apply_time_of_day(true)
	assert_bool(ward.dusk_wave_running()).is_false()
	assert_array(Audio.cue_history).not_contains(["neon_buzz"])
	assert_float(_signs()[0].dim).is_greater(DuskWave.DAY_DIM + 0.2)

func test_resting_through_the_wave_leaves_the_signs_set_for_the_new_hour() -> void:
	GameState.hour = 18.01
	await get_tree().process_frame
	GameState.hour = 13.0
	ward._apply_time_of_day(true)
	assert_bool(ward.dusk_wave_running()).is_false()
	for frame in 30:
		await get_tree().process_frame
	assert_float(_signs()[0].dim).is_equal_approx(DuskWave.DAY_DIM, 0.01)

func test_overcast_day_and_night_light() -> void:
	ward.apply_weather_look("downpour")
	GameState.hour = 13.0
	ward._apply_time_of_day(true)
	var env := ward.environment
	var sky := env.sky.sky_material as ShaderMaterial
	assert_bool(env.ambient_light_color.is_equal_approx(Color(0.55, 0.6, 0.66))).is_true()
	assert_float(env.ambient_light_energy).is_equal_approx(1.4, 0.001)
	assert_bool(env.fog_light_color.is_equal_approx(Color(0.45, 0.5, 0.55))).is_true()
	assert_float(env.tonemap_exposure).is_equal(1.0)
	assert_bool(sky.get_shader_parameter("zenith_color").is_equal_approx(Color(0.34, 0.39, 0.46))).is_true()
	assert_bool(sky.get_shader_parameter("horizon_color").is_equal_approx(Color(0.55, 0.57, 0.6))).is_true()
	GameState.hour = 21.0
	ward._apply_time_of_day(true)
	assert_bool(env.ambient_light_color.is_equal_approx(Color(0.05, 0.08, 0.16))).is_true()
	assert_bool(env.fog_light_color.is_equal_approx(Color(0.10, 0.14, 0.22))).is_true()
	assert_float(env.tonemap_exposure).is_equal_approx(1.22, 0.001)
	assert_bool(sky.get_shader_parameter("zenith_color").is_equal_approx(Color(0.006, 0.012, 0.028))).is_true()
	assert_bool(sky.get_shader_parameter("horizon_color").is_equal_approx(Color(0.05, 0.07, 0.13))).is_true()

func test_water_sheen_only_supplements_night_reflections() -> void:
	var water := ward.builder.kit.water as ShaderMaterial
	GameState.hour = 13.0
	ward._apply_time_of_day(true)
	assert_float(water.get_shader_parameter("sheen")).is_zero()
	GameState.hour = 21.0
	ward._apply_time_of_day(true)
	assert_float(water.get_shader_parameter("sheen")).is_greater(0.0)
