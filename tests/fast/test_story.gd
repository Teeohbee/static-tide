extends GameSuite
# The story of the slice plays through from first meeting to the Ghost Koi. Story only says what happens: each
# beat carries its lines and its effects, and nothing changes until GameState applies them.

func whos(lines: Array) -> Array:
	return lines.map(func(line: Dictionary) -> String: return line.who)

# Plays a beat the way the ward does: apply what it changes, then show its lines
func play(beat: StoryBeat) -> Array:
	GameState.apply_story_effects(beat.effects)
	return beat.lines

func test_a_beat_changes_nothing_until_it_is_applied() -> void:
	var first_greeting := Story.rui_greeting()
	assert_array(first_greeting.lines).is_not_empty()
	assert_array(first_greeting.effects).is_equal([StoryEffect.meet("rui")])
	assert_bool(GameState.talked_to.get("rui", false)).is_false()
	assert_array(Story.rui_greeting().lines).is_equal(first_greeting.lines)  # Still her introduction
	play(first_greeting)
	assert_bool(GameState.talked_to.get("rui", false)).is_true()
	assert_bool(Story.rui_greeting().is_empty()).is_true()

func test_first_visits_introduce_the_locals() -> void:
	assert_array(play(Story.rui_greeting())).is_not_empty()
	assert_array(play(Story.rui_greeting())).is_empty()  # Only once
	var hex_visit := Story.hex_visit()
	assert_array(hex_visit.effects).is_equal([StoryEffect.meet("hex")])
	assert_str(hex_visit.lines[0].who).is_equal(Story.HEX)
	assert_str(hex_visit.lines[-1].text).contains("canal")

func test_hex_has_nothing_for_you_until_a_job_is_ready() -> void:
	GameState.talked_to["hex"] = true
	var empty_handed := Story.hex_visit()
	assert_array(empty_handed.effects).is_empty()
	assert_str(empty_handed.lines[0].text).starts_with("Nothing on the bench.")

func test_telling_rui_releases_the_koi_and_catching_it_ends_the_slice() -> void:
	GameState.talked_to["rui"] = true
	assert_array(play(Story.rui_greeting())).is_empty()  # Nothing to tell her yet
	GameState.set_flag(Story.JOB_7_TOLD)  # The finale's told (tests/fast/test_finale.gd plays it)
	assert_bool(GameState.flag("koi_released")).is_false()
	var telling := Story.rui_greeting()
	assert_array(telling.effects).is_equal([StoryEffect.set_flag("koi_released")])
	assert_array(play(telling)).is_not_empty()
	assert_array(FishDb.candidates("canal", 22.0, GameState.caught, GameState.flags).map(func(f: Dictionary) -> String: return f.id)).contains(["ghost_koi"])
	assert_array(play(Story.rui_greeting())).is_empty()
	GameState.record_catch("ghost_koi", 4.0)
	var ending := Story.rui_greeting()
	assert_array(ending.effects).is_equal([StoryEffect.set_flag("ending_seen")])
	assert_array(play(ending)).is_not_empty()
	assert_bool(GameState.flag("ending_seen")).is_true()

func test_hex_sends_you_to_rui_once_the_finale_is_told() -> void:
	GameState.talked_to["hex"] = true
	GameState.set_flag(Story.JOB_7_TOLD)
	assert_str(Story.hex_visit().lines[0].text).contains("Rui")

func test_the_operator_is_greeted_as_one() -> void:
	GameState.talked_to["hex"] = true
	GameState.set_flag("ending_seen")
	GameState.set_flag("operator")
	assert_str(Story.rui_chat()[0].text).contains("Operator")
	assert_str(Story.hex_visit().lines[0].text).contains("wall's quiet")

func test_rui_always_has_something_to_chat_about() -> void:
	for day in 6:
		GameState.day = day
		assert_array(Story.rui_chat()).is_not_empty()

