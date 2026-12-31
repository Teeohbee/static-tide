extends GameSuite
# Home wears the day's weather: a storm you can see, a sea fog you can't see through

var home: Home

func before_test() -> void:
	super()
	home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home._start_game(true)

func test_the_days_weather_sets_the_rain() -> void:
	GameState.day = 1
	home._apply_weather()
	assert_float(home.look.rain).is_equal(Calendar.RAIN["drizzle"])

func test_a_storm_rocks_the_barge_and_passes() -> void:
	home.apply_weather_look("storm")
	assert_float(home.barge.bob_scale).is_equal(WeatherLook.LOOKS.storm.bob)
	assert_float(home.look.rain).is_equal(Calendar.RAIN["storm"])
	home.apply_weather_look("drizzle")
	assert_float(home.barge.bob_scale).is_equal(WeatherLook.LOOKS.drizzle.bob)

func test_a_storm_slants_the_rain_and_breaks_the_signs_until_it_passes() -> void:
	home.apply_weather_look("drizzle")
	var calm := home.look.slant
	assert_bool(home.look.broken_signs).is_false()
	home.apply_weather_look("storm")
	assert_float(home.look.slant).is_greater(calm + 0.2)
	assert_bool(home.look.broken_signs).is_true()
	home.apply_weather_look("drizzle")
	assert_float(home.look.slant).is_equal(calm)
	assert_bool(home.look.broken_signs).is_false()

func test_the_drawn_sky_follows_the_weather() -> void:
	GameState.hour = 13.0
	home._apply_time_of_day(true)
	home.apply_weather_look("drizzle")
	await get_tree().process_frame
	var overcast := home.look.state.zenith
	home.apply_weather_look("clear")
	await get_tree().process_frame
	assert_float(home.look.state.zenith.b).is_greater(overcast.b)
	assert_float(home.look.sky.stars).is_equal(1.0)
	home.apply_weather_look("drizzle")
	await get_tree().process_frame
	assert_that(home.look.state.zenith).is_equal(overcast)

func test_only_sea_fog_brings_the_mist_down_and_it_is_nearly_dry() -> void:
	home.apply_weather_look("downpour")
	var downpour := home.look.mist
	home.apply_weather_look("fog")
	assert_float(home.look.mist).is_greater(downpour * 2.0)
	assert_float(home.look.rain).is_less(Calendar.RAIN["drizzle"])

func _choose_effects(effects: int) -> void:
	home.settings.screen_effects = effects
	home.apply_settings()

func test_lightning_lights_home_for_under_a_second() -> void:
	Ambience.lightning.emit(1.0)
	await get_tree().process_frame
	assert_float(home.look.lightning.light).is_greater(0.5)
	for frame in 60:
		await get_tree().process_frame
	assert_float(home.look.lightning.light).is_zero()

func test_with_screen_effects_off_home_has_the_thunder_without_the_flash() -> void:
	_choose_effects(GameSettings.EFFECTS_OFF)
	Ambience.lightning.emit(1.0)
	await get_tree().process_frame
	assert_float(home.look.lightning.light).is_zero()

func test_only_full_screen_effects_let_signs_stutter() -> void:
	home.apply_weather_look("storm")
	for effects: int in [GameSettings.EFFECTS_FULL, GameSettings.EFFECTS_REDUCED, GameSettings.EFFECTS_OFF]:
		_choose_effects(effects)
		var stutters := effects == GameSettings.EFFECTS_FULL
		assert_bool(home.look.signs_stutter()).is_equal(stutters)
		assert_float(WardLook.SURFACE.get_shader_parameter("flicker")).is_equal(float(stutters))

func test_a_clear_night_stops_the_rain() -> void:
	GameState.hour = 23.0
	home.apply_weather_look("clear")
	assert_float(home.look.rain).is_zero()
	assert_float(Ambience.rain).is_equal(0.0)
	for db: float in Ambience.rain_targets_db().values():
		assert_float(db).is_equal(RainMix.SILENT_DB)
