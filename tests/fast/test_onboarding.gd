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

func test_hints_seen_survive_a_save() -> void:
	GameState.take_hint(Onboarding.FIRST_MORNING)
	GameState.save()
	GameState.load_from_disk()
	assert_str(GameState.take_hint(Onboarding.FIRST_MORNING)).is_empty()
	assert_str(GameState.take_hint(Onboarding.FIRST_NIGHT)).is_not_empty()

func test_a_new_game_starts_with_every_hint_unseen() -> void:
	GameState.take_hint(Onboarding.FIRST_NIGHT)
	GameState.reset()
	assert_str(GameState.take_hint(Onboarding.FIRST_NIGHT)).is_not_empty()
