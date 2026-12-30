extends GdUnitTestSuite

const DT := 1.0 / 60.0

func _hud() -> Hud:
	var hud: Hud = auto_free(Hud.new())
	add_child(hud)
	return hud

func _run(hud: Hud, seconds: float) -> void:
	for i in roundi(seconds / DT):
		hud._process(DT)

func after_test() -> void:
	UiKit.text_scale = 1.0

func test_no_hud_text_is_under_20_px_at_800p() -> void:
	for part: String in Hud.TEXT:
		assert_int(Hud.TEXT[part]).override_failure_message(part).is_greater_equal(20)

func test_the_hud_steps_back_while_a_menu_or_dialogue_is_open() -> void:
	var hud := _hud()
	hud.dimmed = true
	_run(hud, 0.6)
	assert_float(hud.readout.modulate.a).is_equal_approx(Hud.DIM_ALPHA, 0.01)
	assert_float(hud.prompt_bar.modulate.a).is_equal(1.0)
	assert_float(hud.modulate.a * hud.self_modulate.a).is_equal(1.0)  # A toast over a menu still reads
	hud.dimmed = false
	_run(hud, 0.6)
	assert_float(hud.readout.modulate.a).is_equal(1.0)

func test_a_zone_dims_the_hud_for_menus_and_dialogue_only() -> void:
	for mode: Zone.Mode in Zone.Mode.values():
		var dim: bool = mode in [Zone.Mode.MENU, Zone.Mode.DIALOGUE]
		assert_bool(Zone.hud_dimmed_in(mode)).override_failure_message(Zone.Mode.keys()[mode]).is_equal(dim)

func test_a_toast_wraps_to_the_text_size_even_when_it_changes_mid_toast() -> void:
	var hud := _hud()
	hud.toast(" ".join(Home.NEWS.values()), 60.0)
	for text_scale: float in GameSettings.TEXT_SCALES:
		UiKit.text_scale = text_scale
		hud.apply_text_size()
		for line in hud._toast_lines:
			assert_float(UiKit.BOLD_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(Hud.TOAST_FONT_SIZE)).x) \
				.is_less_equal(Hud.toast_text_width(hud.size.x))

func test_the_prompts_grow_with_the_text_size_until_the_row_is_full() -> void:
	var hud := _hud()
	hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hud.size = Vector2(1280, 800)
	UiKit.text_scale = GameSettings.TEXT_SCALES[-1]
	hud.set_prompts([["A", "Talk"]])
	assert_int(hud.prompt_bar.font_size).is_equal(UiKit.px(Hud.PROMPT_FONT_SIZE))
	hud.set_prompts([["A", "Dive from the terminal"], ["LB", "Next in reach"], ["X", "Cabin"], ["Y", "Ship log"], ["RT", "Throttle"], ["LT", "Astern"]])
	assert_int(hud.prompt_bar.font_size).is_between(Hud.PROMPT_FONT_SIZE, UiKit.px(Hud.PROMPT_FONT_SIZE) - 1)
	assert_float(hud.prompt_bar.total_width()).is_less_equal(1280.0)

func test_the_readout_gives_the_date_and_names_lantern_night() -> void:
	assert_str(Hud.date_line(2)).is_equal("BLOOM RAIN 2  //  DAY 02")
	assert_str(Hud.date_line(7)).is_equal("LANTERN NIGHT  //  DAY 07")
