extends GdUnitTestSuite

const DT := 1.0 / 60.0

func _hud() -> Hud:
	var hud: Hud = auto_free(Hud.new())
	add_child(hud)
	return hud

func _run(hud: Hud, seconds: float) -> void:
	for i in roundi(seconds / DT):
		hud._process(DT)

func test_no_hud_text_is_under_20_px_at_800p() -> void:
	for part in Hud.TEXT:
		assert_int(Hud.TEXT[part]).override_failure_message(part).is_greater_equal(20)

func test_the_hud_steps_back_while_a_menu_dialogue_or_the_log_is_open() -> void:
	var hud := _hud()
	hud.dimmed = true
	_run(hud, 0.6)
	assert_float(hud.self_modulate.a).is_equal_approx(Hud.DIM_ALPHA, 0.01)
	assert_float(hud.prompt_bar.modulate.a).is_equal(1.0)
	hud.dimmed = false
	_run(hud, 0.6)
	assert_float(hud.self_modulate.a).is_equal(1.0)

func test_the_ward_dims_the_hud_for_menus_dialogue_and_the_log_only() -> void:
	for mode in Ward.Mode.values():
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

func test_a_toast_clears_a_place_card_rather_than_stacking_on_it() -> void:
	var hud := _hud()
	hud.show_place("market", "Market Jetty")
	_run(hud, 0.5)
	hud.toast("Hex: call me.")
	_run(hud, 0.6)
	assert_bool(hud.toast_showing() and hud.place_showing()).is_false()
