extends GameSuite

@warning_ignore("unused_parameter")
func before(do_skip := true, skip_reason := "The old world's look; the game now runs in world_v2") -> void:
	pass

func test_the_arcade_look_can_be_switched_from_display_settings() -> void:
	var ward: Variant = auto_free(load("res://world/ward.tscn").instantiate()) as Node
	add_child(ward)
	ward._start_game(true)
	assert_object(ward.camera.environment).is_not_null()
	ward.settings.arcade_look = false
	ward.apply_settings()
	ward.set_retro_filter(true)
	ward.barge.position = WardBuilder.SPOTS.arcade
	var camera: Variant = ward.camera
	var viewport: Variant = camera.get_viewport()
	var feed_environment: Variant = ward.feed_camera.environment
	var grade: Variant = ward.grade.material as ShaderMaterial
	assert_object(camera.environment).is_null()
	assert_int(grade.get_shader_parameter("mode")).is_equal(1)

	var display := SettingsMenu.new(ward)
	display.group = SettingsMenu.Group.DISPLAY
	ward.open_menu(display)
	var trial_row := -1
	for index: int in ward.menu.options.size():
		if ward.menu.options[index].id == "arcade_look":
			trial_row = index
			break
	assert_int(trial_row).is_greater_equal(0)
	if trial_row < 0:
		return
	ward.menu.select(trial_row)
	display.choose("arcade_look")
	assert_bool(GameSettings.load_from(Ward.settings_path).arcade_look).is_true()
	assert_object(camera.environment).is_not_null()
	assert_int(grade.get_shader_parameter("mode")).is_equal(0)

	GameState.hour = 13.0
	ward.start_fishing()
	await get_tree().process_frame
	assert_str(ward.active_reel().spot).is_equal("arcade")
	assert_bool(ward.hud.visible).is_true()
	assert_object(camera.get_viewport()).is_same(viewport)
	var trial_environment: Variant = camera.environment
	ward.stop_fishing()

	ward.open_terminal()
	await get_tree().process_frame
	assert_object(camera.environment).is_not_null()
	assert_object(ward.feed_camera.environment).is_same(feed_environment)
	ward._set_mode(Ward.Mode.ROAM)

	ward.barge.position = WardBuilder.BARGE_START
	await get_tree().process_frame
	assert_object(camera.environment).is_not_null()
	assert_int(grade.get_shader_parameter("mode")).is_equal(0)
	ward.barge.position = WardBuilder.SPOTS.arcade
	GameState.hour = Clock.DUSK_START
	await get_tree().process_frame
	assert_object(camera.environment).is_same(trial_environment)

	ward.open_menu(display)
	display.choose("arcade_look")
	assert_object(camera.environment).is_null()
	assert_int(grade.get_shader_parameter("mode")).is_equal(1)
	assert_bool(GameSettings.load_from(Ward.settings_path).arcade_look).is_false()
	assert_bool(GameSettings.load_from(Ward.settings_path).retro_filter).is_true()

func test_changing_quality_keeps_the_trial_and_restores_retro_when_disabled() -> void:
	var ward: Variant = auto_free(load("res://world/ward.tscn").instantiate()) as Node
	add_child(ward)
	ward._start_game(true)
	ward.barge.position = WardBuilder.SPOTS.arcade
	ward.settings.retro_filter = true
	ward.settings.arcade_look = true
	ward.settings.quality = GameSettings.QUALITY_DECK
	ward.apply_settings()
	assert_object(ward.camera.environment).is_not_null()
	assert_int((ward.grade.material as ShaderMaterial).get_shader_parameter("mode")).is_equal(0)

	ward.settings.quality = GameSettings.QUALITY_HIGH
	ward.apply_settings()
	assert_object(ward.camera.environment).is_not_null()
	ward.settings.arcade_look = false
	ward.apply_settings()
	assert_object(ward.camera.environment).is_null()
	assert_int((ward.grade.material as ShaderMaterial).get_shader_parameter("mode")).is_equal(1)

func test_the_trial_follows_the_player_across_the_ward_and_ashore() -> void:
	var ward: Variant = auto_free(load("res://world/ward.tscn").instantiate()) as Node
	add_child(ward)
	ward._start_game(true)
	ward.settings.arcade_look = true
	ward.barge.position = WardBuilder.BARGE_START
	ward.apply_settings()
	assert_object(ward.camera.environment).is_not_null()

	ward.shore.go("jetty")
	await get_tree().process_frame
	assert_object(ward.camera.environment).is_not_null()
	ward.shore.enter_shop()
	await get_tree().process_frame
	assert_object(ward.camera.environment).is_not_null()
	ward.shore.leave_shop()

	ward.settings.arcade_look = false
	ward.apply_settings()
	assert_object(ward.camera.environment).is_null()
