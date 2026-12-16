extends GameSuite

const SYMBOLS := ["☆", "★", "♥", "♡"]

func _scripts_under(dir: String) -> Array:
	var found := []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			found.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		found.append_array(_scripts_under(dir.path_join(sub)))
	return found

func test_no_menu_or_hud_string_spells_stars_or_hearts_as_characters() -> void:
	for dir in ["res://ui", "res://world", "res://core", "res://terminal"]:
		for path in _scripts_under(dir):
			var text := FileAccess.get_file_as_string(path)
			for symbol in SYMBOLS:
				assert_bool(text.contains(symbol)).override_failure_message("%s has %s" % [path, symbol]).is_false()

func test_hearts_and_stars_read_as_counts_in_plain_text() -> void:
	assert_str(Locals.heart_text(0)).is_equal("0/%d" % Locals.MAX_HEARTS)
	assert_str(FishDb.star_text(2)).is_equal("2/3")

func test_menu_rows_carry_hearts_as_a_meter_to_draw() -> void:
	var row := WardMenu.gift_row("rui")
	assert_array(row.meter).is_equal(["heart", Locals.hearts(GameState.friendship.get("rui", 0)), Locals.MAX_HEARTS])
	assert_str(row.get("value", "")).is_empty()

func test_a_hollow_star_is_an_outline_and_a_filled_one_is_solid() -> void:
	var canvas := RecordingCanvas.new()
	UiKit.draw_star(canvas, Vector2.ZERO, 10.0, UiKit.AMBER, true)
	UiKit.draw_star(canvas, Vector2.ZERO, 10.0, UiKit.DIM, false)
	assert_array(canvas.calls).is_equal(["polygon", "polyline"])

func test_a_heart_draws_as_a_shape() -> void:
	var canvas := RecordingCanvas.new()
	UiKit.draw_heart(canvas, Vector2.ZERO, 10.0, UiKit.PINK, true)
	UiKit.draw_heart(canvas, Vector2.ZERO, 10.0, UiKit.DIM, false)
	assert_array(canvas.calls).is_equal(["polygon", "polyline"])

func test_a_full_cooler_says_full_and_pulses() -> void:
	GameState.cooler.clear()
	assert_str(Hud.cooler_text()).not_contains("FULL")
	while not GameState.cooler_full():
		GameState.cooler.append({"id": "chrome_carp", "weight": 1.0})
	assert_str(Hud.cooler_text()).contains("FULL")
	assert_float(absf(Hud.full_pulse(0.0) - Hud.full_pulse(0.4))).is_greater(0.2)

func test_red_is_for_alerts_and_rewards_so_the_log_and_gifts_are_not_red() -> void:
	var log: FishLog = auto_free(FishLog.new())
	var style := log.get_theme_stylebox("panel") as CutPanelStyle
	assert_that(style.accent).is_not_equal(UiKit.RED)
	assert_that(FishLog.SELECTION).is_not_equal(UiKit.RED)
	assert_that(GiftMenu.ACCENT).is_not_equal(UiKit.RED)

func test_the_haul_marks_where_amber_starts_and_ticks_when_it_crosses() -> void:
	assert_float(TraceView.AMBER_AT).is_equal(60.0)
	assert_bool(TraceView.crossed_into_amber(55.0, 61.0)).is_true()
	assert_bool(TraceView.crossed_into_amber(61.0, 70.0)).is_false()
	assert_bool(TraceView.crossed_into_amber(65.0, 50.0)).is_false()
	assert_bool(Audio.CUES.has("strain_warn")).is_true()
