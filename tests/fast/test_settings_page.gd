extends GdUnitTestSuite

func after_test() -> void:
	UiKit.text_scale = 1.0

func test_text_size_scales_the_menu_and_dialogue_type() -> void:
	var sizes := {}
	for scale in GameSettings.TEXT_SCALES:
		UiKit.text_scale = scale
		var menu: ChoiceMenu = auto_free(ChoiceMenu.new())
		menu.open("Settings", [{"id": "a", "text": "Music", "value": "5 / 5", "desc": "Loud."}])
		var dialogue: DialogueBox = auto_free(DialogueBox.new())
		dialogue.apply_text_size()
		sizes[scale] = [menu.desc_label.get_theme_font_size("font_size"), menu.title_label.get_theme_font_size("font_size"),
			dialogue.text_label.get_theme_font_size("font_size"), menu.row_font_size()]
	for i in 4:
		assert_int(sizes[1.3][i]).is_equal(roundi(sizes[1.0][i] * 1.3))
		assert_int(sizes[1.15][i]).is_greater(sizes[1.0][i])

func test_bigger_text_shows_fewer_menu_rows_so_it_still_fits_the_deck() -> void:
	var options := []
	for i in 12:
		options.append({"id": str(i), "text": "Row %d" % i, "desc": "A row."})
	for scale in GameSettings.TEXT_SCALES:
		UiKit.text_scale = scale
		var menu: ChoiceMenu = auto_free(ChoiceMenu.new())
		add_child(menu)
		menu.open("Long", options)
		await await_idle_frame()
		assert_float(menu.get_combined_minimum_size().y).override_failure_message(str(scale)).is_less_equal(ChoiceMenu.MAX_HEIGHT)

func test_reduced_effects_drop_the_glitch_fringe_and_grain_and_off_fades_plainly() -> void:
	var fx: ScreenFx = auto_free(ScreenFx.new())
	var film := fx.filter.material as ShaderMaterial
	fx.set_effects(GameSettings.EFFECTS_FULL)
	assert_float(film.get_shader_parameter("fringe")).is_greater(0.0)
	fx.set_effects(GameSettings.EFFECTS_REDUCED)
	fx.glitch(1.0)
	fx._process(0.0)
	assert_float(film.get_shader_parameter("glitch")).is_equal(0.0)
	assert_float(film.get_shader_parameter("fringe")).is_equal(0.0)
	assert_float(film.get_shader_parameter("grain")).is_equal(0.0)
	assert_bool(fx.fades_plainly()).is_false()
	fx.set_effects(GameSettings.EFFECTS_OFF)
	assert_bool(fx.fades_plainly()).is_true()
	assert_bool(TitleScreen.ticker_moves(GameSettings.EFFECTS_OFF)).is_false()
	assert_bool(TitleScreen.ticker_moves(GameSettings.EFFECTS_REDUCED)).is_true()
	assert_float(absf(TitleScreen.logo_jitter(0.05, GameSettings.EFFECTS_FULL))).is_greater(0.0)
	assert_float(TitleScreen.logo_jitter(0.05, GameSettings.EFFECTS_REDUCED)).is_equal(0.0)

func test_instant_text_shows_the_whole_line_at_once() -> void:
	var box: DialogueBox = auto_free(DialogueBox.new())
	box.chars_per_second = GameSettings.TEXT_SPEEDS[GameSettings.TEXT_SPEED_INSTANT]
	box.play([{"who": "Rui", "text": "The tide's turning."}])
	box._process(0.016)
	assert_bool(box.is_typing()).is_false()

func test_toggle_reeling_starts_on_a_press_and_stops_on_the_next() -> void:
	var latched := false
	var held: bool
	for frame: Array in [[true, true], [false, false], [false, false]]:
		var step := FishMode.reel_input(true, latched, frame[0], frame[1])
		held = step[0]
		latched = step[1]
	assert_bool(held).is_true()
	var step := FishMode.reel_input(true, latched, true, true)
	assert_bool(step[0]).is_false()
	assert_bool(FishMode.reel_input(false, false, true, false)[0]).is_true()
	assert_bool(FishMode.reel_input(false, true, false, false)[0]).is_false()

func test_no_setting_names_a_button_by_its_letter() -> void:
	for group in SettingsMenu.Group.size():
		for row: Dictionary in SettingsMenu.group_rows(group as SettingsMenu.Group, GameSettings.new(), true):
			assert_str(row.get("desc", "")).override_failure_message(row.id).not_contains(" A ")
