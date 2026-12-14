extends GameSuite
# Onboarding (plan R1): a hint at each first time that matters, shown once and remembered in the save. The rules
# are Onboarding and GameState.take_hint; the ward shows them as toasts.

func test_a_hint_shows_the_first_time_only() -> void:
	var first := GameState.take_hint(Onboarding.FIRST_NIGHT)
	assert_str(first).is_not_empty()
	assert_str(GameState.take_hint(Onboarding.FIRST_NIGHT)).is_empty()

func test_an_unknown_moment_has_no_hint() -> void:
	assert_str(GameState.take_hint("no_such_moment")).is_empty()

func test_every_hint_has_something_to_say() -> void:
	for moment in Onboarding.HINTS:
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
