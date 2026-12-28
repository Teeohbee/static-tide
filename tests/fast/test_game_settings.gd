extends GdUnitTestSuite
# The player's settings: volumes, quality, the retro filter and the terminal's CRT, kept outside the save

const SCRATCH_PATH := "user://test_settings.cfg"

func before_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH_PATH))

func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH_PATH))

func test_a_first_launch_has_full_volumes_auto_quality_and_a_faint_crt() -> void:
	var settings := GameSettings.load_from(SCRATCH_PATH)
	assert_int(settings.music).is_equal(GameSettings.VOLUME_STEPS)
	assert_int(settings.effects).is_equal(GameSettings.VOLUME_STEPS)
	assert_int(settings.ambience).is_equal(GameSettings.VOLUME_STEPS)
	assert_int(settings.voice).is_equal(GameSettings.VOLUME_STEPS)
	assert_str(settings.quality).is_equal(GameSettings.QUALITY_AUTO)
	assert_bool(settings.retro_filter).is_false()
	assert_int(settings.crt).is_equal(1)

func test_settings_come_back_the_same_after_saving() -> void:
	var settings := GameSettings.load_from(SCRATCH_PATH)
	settings.music = 2
	settings.effects = 0
	settings.ambience = 4
	settings.voice = 1
	settings.quality = GameSettings.QUALITY_DECK
	settings.retro_filter = true
	settings.crt = 3
	settings.save()
	var loaded := GameSettings.load_from(SCRATCH_PATH)
	assert_int(loaded.music).is_equal(2)
	assert_int(loaded.effects).is_equal(0)
	assert_int(loaded.ambience).is_equal(4)
	assert_int(loaded.voice).is_equal(1)
	assert_str(loaded.quality).is_equal(GameSettings.QUALITY_DECK)
	assert_bool(loaded.retro_filter).is_true()
	assert_int(loaded.crt).is_equal(3)

func test_the_retro_filter_saved_before_this_menu_existed_is_kept() -> void:
	var old_file := ConfigFile.new()
	old_file.set_value("display", "retro_filter", true)
	old_file.save(SCRATCH_PATH)
	var loaded := GameSettings.load_from(SCRATCH_PATH)
	assert_bool(loaded.retro_filter).is_true()
	assert_bool(loaded.arcade_look).is_false()

func test_a_volume_step_is_a_level_in_decibels_and_zero_is_silent() -> void:
	assert_float(GameSettings.volume_offset_db(GameSettings.VOLUME_STEPS)).is_equal_approx(0.0, 0.001)
	assert_float(GameSettings.volume_offset_db(0)).is_less_equal(-60.0)
	assert_float(GameSettings.volume_offset_db(2)).is_less(GameSettings.volume_offset_db(3))

func test_stepping_a_setting_goes_round() -> void:
	assert_int(GameSettings.next_volume(GameSettings.VOLUME_STEPS)).is_equal(0)
	assert_int(GameSettings.next_volume(2)).is_equal(3)
	assert_str(GameSettings.next_quality(GameSettings.QUALITY_AUTO)).is_equal(GameSettings.QUALITY_DECK)
	assert_str(GameSettings.next_quality(GameSettings.QUALITY_HIGH)).is_equal(GameSettings.QUALITY_AUTO)
	assert_int(GameSettings.next_crt(GameSettings.CRT_SCAN_ALPHAS.size() - 1)).is_equal(0)

func test_auto_quality_follows_the_screen_and_a_choice_overrides_it() -> void:
	assert_bool(GameSettings.uses_deck_preset(GameSettings.QUALITY_AUTO, true)).is_true()
	assert_bool(GameSettings.uses_deck_preset(GameSettings.QUALITY_AUTO, false)).is_false()
	assert_bool(GameSettings.uses_deck_preset(GameSettings.QUALITY_DECK, false)).is_true()
	assert_bool(GameSettings.uses_deck_preset(GameSettings.QUALITY_HIGH, true)).is_false()

func test_a_crt_step_off_is_no_scanlines() -> void:
	assert_float(GameSettings.CRT_SCAN_ALPHAS[0]).is_equal(0.0)


func test_brisk_walk_starts_off_and_is_kept() -> void:
	var settings := GameSettings.load_from(SCRATCH_PATH)
	assert_bool(settings.brisk_walk).is_false()
	settings.brisk_walk = true
	settings.save()
	assert_bool(GameSettings.load_from(SCRATCH_PATH).brisk_walk).is_true()

func test_invert_y_starts_off_and_is_kept() -> void:
	var settings := GameSettings.load_from(SCRATCH_PATH)
	assert_bool(settings.invert_y).is_false()
	settings.invert_y = true
	settings.save()
	assert_bool(GameSettings.load_from(SCRATCH_PATH).invert_y).is_true()

func test_spot_outlines_start_off_and_are_kept() -> void:
	var settings := GameSettings.load_from(SCRATCH_PATH)
	assert_bool(settings.spot_outlines).is_false()
	settings.spot_outlines = true
	settings.save()
	assert_bool(GameSettings.load_from(SCRATCH_PATH).spot_outlines).is_true()

func test_rumble_strength_is_kept_and_starts_at_normal() -> void:
	var path := "user://test_settings_rumble.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var settings := GameSettings.load_from(path)
	assert_int(settings.rumble).is_equal(2)
	settings.rumble = GameSettings.next_rumble(settings.rumble)
	settings.save()
	assert_int(GameSettings.load_from(path).rumble).is_equal(3)
	assert_int(GameSettings.next_rumble(3)).is_equal(0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func test_a_first_launch_reads_at_normal_size_and_speed_with_full_effects_and_held_reeling() -> void:
	var settings := GameSettings.load_from(SCRATCH_PATH)
	assert_int(settings.text_size).is_equal(0)
	assert_int(settings.screen_effects).is_equal(GameSettings.EFFECTS_FULL)
	assert_int(settings.text_speed).is_equal(GameSettings.TEXT_SPEED_NORMAL)
	assert_bool(settings.reel_toggle).is_false()
	assert_bool(settings.winch_toggle).is_false()
	assert_int(settings.frame_cap).is_equal(GameSettings.FRAME_CAP_AUTO)

func test_the_new_settings_come_back_the_same_after_saving() -> void:
	var settings := GameSettings.load_from(SCRATCH_PATH)
	settings.text_size = 2
	settings.screen_effects = GameSettings.EFFECTS_OFF
	settings.text_speed = GameSettings.TEXT_SPEED_INSTANT
	settings.reel_toggle = true
	settings.winch_toggle = true
	settings.frame_cap = 1
	settings.save()
	var loaded := GameSettings.load_from(SCRATCH_PATH)
	assert_int(loaded.text_size).is_equal(2)
	assert_int(loaded.screen_effects).is_equal(GameSettings.EFFECTS_OFF)
	assert_int(loaded.text_speed).is_equal(GameSettings.TEXT_SPEED_INSTANT)
	assert_bool(loaded.reel_toggle).is_true()
	assert_bool(loaded.winch_toggle).is_true()
	assert_int(loaded.frame_cap).is_equal(1)

func test_an_old_settings_file_takes_defaults_for_the_keys_it_lacks_and_clamps_the_rest() -> void:
	var file := ConfigFile.new()
	file.set_value("audio", "music", 3)
	file.set_value("display", "text_size", 9)
	file.save(SCRATCH_PATH)
	var settings := GameSettings.load_from(SCRATCH_PATH)
	assert_int(settings.music).is_equal(3)
	assert_int(settings.text_size).is_equal(GameSettings.TEXT_SCALES.size() - 1)
	assert_int(settings.text_speed).is_equal(GameSettings.TEXT_SPEED_NORMAL)
	assert_int(settings.frame_cap).is_equal(GameSettings.FRAME_CAP_AUTO)

func test_the_frame_cap_is_off_unless_chosen_so_vsync_sets_the_pace() -> void:
	assert_int(GameSettings.frame_cap_fps(GameSettings.FRAME_CAP_AUTO)).is_equal(0)
	assert_array(GameSettings.FRAME_CAPS).is_equal([30, 40, 60, 0])
	assert_int(GameSettings.frame_cap_fps(0)).is_equal(30)

func test_text_speed_runs_from_slow_to_instant_with_today_as_normal() -> void:
	assert_float(GameSettings.TEXT_SPEEDS[GameSettings.TEXT_SPEED_NORMAL]).is_equal(52.0)
	assert_float(GameSettings.TEXT_SPEEDS[0]).is_less(52.0)
	assert_float(GameSettings.TEXT_SPEEDS[2]).is_greater(52.0)
	assert_float(GameSettings.TEXT_SPEEDS[GameSettings.TEXT_SPEED_INSTANT]).is_equal(INF)

func test_the_arcade_look_is_on_until_the_player_turns_it_off() -> void:
	assert_bool(GameSettings.load_from("user://no_such_settings.cfg").arcade_look).is_true()
	var old_file := ConfigFile.new()
	old_file.set_value("audio", "music", 3)
	old_file.save(SCRATCH_PATH)
	assert_bool(GameSettings.load_from(SCRATCH_PATH).arcade_look).is_true()
	old_file.set_value("display", "arcade_trial", false)
	old_file.save(SCRATCH_PATH)
	assert_bool(GameSettings.load_from(SCRATCH_PATH).arcade_look).is_false()

func test_arcade_look_selection_survives_restart() -> void:
	var settings := GameSettings.load_from(SCRATCH_PATH)
	settings.arcade_look = true
	settings.save()
	assert_bool(GameSettings.load_from(SCRATCH_PATH).arcade_look).is_true()
	settings.arcade_look = false
	settings.save()
	assert_bool(GameSettings.load_from(SCRATCH_PATH).arcade_look).is_false()
