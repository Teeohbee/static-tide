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

func test_the_hud_steps_back_while_a_menu_dialogue_or_the_log_is_open() -> void:
	var hud := _hud()
	hud.dimmed = true
	_run(hud, 0.6)
	assert_float(hud.readout.modulate.a).is_equal_approx(Hud.DIM_ALPHA, 0.01)
	assert_float(hud.prompt_bar.modulate.a).is_equal(1.0)
	assert_float(hud.modulate.a * hud.self_modulate.a).is_equal(1.0)  # A toast over a menu still reads
	hud.dimmed = false
	_run(hud, 0.6)
	assert_float(hud.readout.modulate.a).is_equal(1.0)

func test_the_ward_dims_the_hud_for_menus_dialogue_and_the_log_only() -> void:
	for mode: Ward.Mode in Ward.Mode.values():
		var dim: bool = mode in [Ward.Mode.MENU, Ward.Mode.DIALOGUE, Ward.Mode.LOG]
		assert_bool(Ward.hud_dimmed_in(mode)).override_failure_message(Ward.Mode.keys()[mode]).is_equal(dim)

func test_a_place_card_waits_for_the_comms_toast() -> void:
	var hud := _hud()
	hud.toast("Rui: the eels are running.")
	_run(hud, 0.5)
	hud.show_place("market", "Market Jetty")
	assert_bool(hud.place_showing()).is_false()
	_run(hud, 3.5)
	assert_bool(hud.toast_showing()).is_false()
	_run(hud, 0.3)
	assert_bool(hud.place_showing()).is_true()

func test_a_place_card_waits_for_dialogue_to_close() -> void:
	var hud := _hud()
	hud.show_place("market", "Market Jetty")
	_run(hud, 0.2)
	hud.dimmed = true
	assert_bool(hud.place_showing()).is_false()
	_run(hud, 6.0)
	assert_bool(hud.place_showing()).is_false()
	hud.dimmed = false
	_run(hud, 0.2)
	assert_bool(hud.place_showing()).is_true()

func test_a_toast_clears_a_place_card_rather_than_stacking_on_it() -> void:
	var hud := _hud()
	hud.show_place("market", "Market Jetty")
	_run(hud, 0.5)
	hud.toast("Hex: call me.")
	_run(hud, 0.6)
	assert_bool(hud.toast_showing() and hud.place_showing()).is_false()

func test_a_toast_straight_after_a_place_card_holds_the_card_back_rather_than_cutting_it() -> void:
	var hud := _hud()
	hud.show_place("canal", "Neon Canal")
	hud.toast("SONAR: carp below.")
	_run(hud, 0.2)
	assert_bool(hud.place_showing()).is_false()
	_run(hud, 3.8)
	assert_bool(hud.place_showing()).is_true()

func test_a_waiting_place_card_waits_for_a_second_toast_too() -> void:
	var hud := _hud()
	hud.toast("First.")
	_run(hud, 0.2)
	hud.show_place("market", "Market Jetty")
	_run(hud, 1.0)
	hud.toast("A second, longer message that keeps the comms strip up a while.", 5.0)
	for i in 400:
		hud._process(DT)
		assert_bool(hud.toast_showing() and hud.place_showing()).is_false()

func test_a_change_while_the_hud_is_away_shows_when_it_comes_back() -> void:
	GameState.reset()
	var hud := _hud()
	_run(hud, 0.1)
	assert_str(hud.lead.title).is_equal("Tonight")
	hud.visible = false
	JobBook.open_job(GameState.jobs, "job_1")
	GameState.changed.emit()
	hud.visible = true
	_run(hud, 0.1)
	assert_str(hud.lead.title).is_equal("The unaddressed letter")
	GameState.reset()

func test_a_lead_is_worked_out_once_not_every_frame() -> void:
	GameState.reset()
	var hud := _hud()
	_run(hud, 0.1)
	JobBook.open_job(GameState.jobs, "job_1")  # Nothing announced it, so nothing should be reading the job files
	_run(hud, 0.1)
	assert_str(hud.lead.title).is_equal("Tonight")
	GameState.reset()

func test_every_lead_fits_the_hud() -> void:
	for job_id in JobBook.job_ids():
		var job := JobBook.load_job(job_id)
		var sites := {}
		for record_id: String in job.records:
			sites[ShipLog.record(record_id).site] = true
		var text := ShipLog.waters_text(sites.keys().map(func(site: String) -> String: return FishDb.SPOT_NAMES[site]))
		assert_float(UiKit.BOLD_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Hud.TEXT.lead).x) \
			.override_failure_message(text).is_less_equal(Hud.LEAD_MAX_WIDTH)
		assert_float(UiKit.MONO_FONT.get_string_size(String(job.title).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, Hud.TEXT.log).x) \
			.override_failure_message(job.title).is_less_equal(Hud.LEAD_MAX_WIDTH)

func test_a_toast_wraps_to_the_text_size_even_when_it_changes_mid_toast() -> void:
	var hud := _hud()
	hud.toast(Onboarding.HINTS[Onboarding.FIRST_MORNING], 60.0)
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
