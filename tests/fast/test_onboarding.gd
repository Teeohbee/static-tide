extends GameSuite
# Onboarding (plan R1): a hint at each first time that matters, shown once and remembered in the save. The rules
# are Onboarding and GameState.take_hint; the ward shows them as toasts.

func test_a_hint_shows_the_first_time_only() -> void:
	var first := GameState.take_hint(Onboarding.FIRST_NIGHT)
	assert_str(first).is_not_empty()
	assert_str(GameState.take_hint(Onboarding.FIRST_NIGHT)).is_empty()

func test_the_first_job_names_the_waters_that_hold_the_rest_of_it() -> void:
	for site: String in ["drain", "market"]:
		assert_str(Onboarding.HINTS[Onboarding.FIRST_JOB]).contains(FishDb.SPOT_NAMES[site])

func test_an_unknown_moment_has_no_hint() -> void:
	assert_str(GameState.take_hint("no_such_moment")).is_empty()

func test_every_hint_has_something_to_say() -> void:
	for moment: String in Onboarding.HINTS:
		var text: String = Onboarding.HINTS[moment]
		assert_str(text).override_failure_message(moment).is_not_empty()

func test_a_hint_taken_stays_seen_without_another_save() -> void:
	GameState.take_hint(Onboarding.FIRST_MORNING)
	GameState.load_from_disk()
	assert_str(GameState.take_hint(Onboarding.FIRST_MORNING)).is_empty()
	assert_str(GameState.take_hint(Onboarding.FIRST_NIGHT)).is_not_empty()

func test_a_new_game_starts_with_every_hint_unseen() -> void:
	GameState.take_hint(Onboarding.FIRST_NIGHT)
	GameState.reset()
	assert_str(GameState.take_hint(Onboarding.FIRST_NIGHT)).is_not_empty()

func test_an_older_save_under_way_shows_no_hints() -> void:
	GameState.day = 30
	GameState.save()
	_drop_hints_from_the_save()
	GameState.load_from_disk()
	assert_str(GameState.take_hint(Onboarding.FIRST_NIGHT)).is_empty()

func test_an_older_save_on_its_first_day_still_shows_them() -> void:
	GameState.save()
	_drop_hints_from_the_save()
	GameState.load_from_disk()
	assert_str(GameState.take_hint(Onboarding.FIRST_NIGHT)).is_not_empty()

func _drop_hints_from_the_save() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.save_file_path))
	data.erase("hints_seen")
	var file := FileAccess.open(GameState.save_file_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

# The toast wraps instead of running off the edge; at the Deck's 1280 px a hint must still fit its three lines
func test_every_hint_fits_the_toast_on_a_deck() -> void:
	for moment: String in Onboarding.HINTS:
		var lines := Hud.wrap_toast(Onboarding.HINTS[moment], Hud.toast_text_width(1280.0))
		assert_int(lines.size()).override_failure_message("%s wraps to %d lines" % [moment, lines.size()]).is_less_equal(Hud.TOAST_MAX_LINES)

func test_a_wrapped_toast_keeps_every_word_in_order() -> void:
	var text: String = Onboarding.HINTS[Onboarding.FIRST_NIGHT]
	var lines := Hud.wrap_toast(text, Hud.toast_text_width(1280.0))
	assert_int(lines.size()).is_greater(1)
	assert_str(" ".join(lines)).is_equal(text)

func test_each_line_of_a_wrapped_toast_fits_its_width() -> void:
	var width := Hud.toast_text_width(1280.0)
	for line in Hud.wrap_toast(Onboarding.HINTS[Onboarding.FIRST_MORNING], width):
		assert_float(UiKit.BOLD_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, Hud.TOAST_FONT_SIZE).x).is_less_equal(width)

func test_a_longer_toast_stays_up_longer() -> void:
	var width := Hud.toast_text_width(1280.0)
	assert_float(Hud.toast_seconds("Short.", 3.5, width)).is_equal(3.5)
	var two_lines := "%s %s" % ["Incomprehensibilities".repeat(3), "Incomprehensibilities".repeat(3)]
	assert_float(Hud.toast_seconds(two_lines, 3.5, width)).is_equal(3.5 + Hud.EXTRA_LINE_SECONDS)

func test_a_toast_stays_until_its_been_read() -> void:
	for moment: String in Onboarding.HINTS:
		var hint: String = Onboarding.HINTS[moment]
		assert_float(Hud.toast_seconds(hint, 1.0, Hud.toast_text_width(1280.0))).override_failure_message(moment).is_greater_equal(Fleeting.seconds_to_read(hint))
