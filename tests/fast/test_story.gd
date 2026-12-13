extends GameSuite
# The story of the slice plays through from first meeting to the Ghost Koi. Story only says what happens: each
# beat carries its lines and its effects, and nothing changes until GameState applies them.

func whos(lines: Array) -> Array:
	return lines.map(func(line): return line.who)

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

func test_hex_decodes_one_shard_a_visit_in_order() -> void:
	GameState.talked_to["hex"] = true
	GameState.record_catch("shard_1", 0.3)
	GameState.record_catch("shard_2", 0.2)
	var first_visit := Story.hex_visit()
	assert_array(first_visit.effects).is_equal([StoryEffect.decode("shard_1")])
	assert_array(whos(play(first_visit))).contains([Story.LOG])
	assert_array(GameState.decoded).is_equal(["shard_1"])
	play(Story.hex_visit())
	assert_array(GameState.decoded).is_equal(["shard_1", "shard_2"])
	var empty_handed := Story.hex_visit()
	assert_array(empty_handed.effects).is_empty()
	assert_array(whos(empty_handed.lines)).not_contains([Story.LOG])

func test_telling_rui_releases_the_koi_and_catching_it_ends_the_slice() -> void:
	GameState.talked_to["rui"] = true
	GameState.talked_to["hex"] = true
	for id in ["shard_1", "shard_2", "shard_3"]:
		GameState.record_catch(id, 0.3)
		play(Story.hex_visit())
	assert_bool(GameState.flag("koi_released")).is_false()
	var telling := Story.rui_greeting()
	assert_array(telling.effects).is_equal([StoryEffect.set_flag("koi_released")])
	assert_array(play(telling)).is_not_empty()
	assert_array(FishDb.candidates("canal", 22.0, GameState.caught, GameState.flags).map(func(f): return f.id)).contains(["ghost_koi"])
	assert_array(play(Story.rui_greeting())).is_empty()
	GameState.record_catch("ghost_koi", 4.0)
	var ending := Story.rui_greeting()
	assert_array(ending.effects).is_equal([StoryEffect.set_flag("ending_seen")])
	assert_array(play(ending)).is_not_empty()
	assert_bool(GameState.flag("ending_seen")).is_true()

func test_rui_always_has_something_to_chat_about() -> void:
	for day in 6:
		GameState.day = day
		assert_array(Story.rui_chat()).is_not_empty()

func test_the_estuary_shards_carry_on_past_the_koi_and_end_with_an_operator() -> void:
	GameState.talked_to["rui"] = true
	GameState.talked_to["hex"] = true
	for id in ["shard_1", "shard_2", "shard_3"]:
		GameState.record_catch(id, 0.3)
		play(Story.hex_visit())
	play(Story.rui_greeting())
	GameState.record_catch("ghost_koi", 4.0)
	play(Story.rui_greeting())
	# Hex points the way down the Washline Cut, and the shards come at the arcade, the gate and the light
	assert_str(play(Story.hex_visit())[-1].text).contains("Sunken Arcade")
	assert_array(FishDb.candidates("arcade", 12.0, GameState.caught, GameState.flags).map(func(f): return f.id)).contains(["shard_4"])
	for spot_shard in [["arcade", "shard_4"], ["floodgate", "shard_5"], ["estuary", "shard_6"]]:
		assert_bool(FishDb.spot_has_waiting_shard(spot_shard[0], 12.0, GameState.caught, GameState.flags)).override_failure_message(spot_shard[1]).is_true()
		GameState.record_catch(spot_shard[1], 0.5)
		var decoding := Story.hex_visit()
		if spot_shard[1] == "shard_6":
			assert_array(decoding.effects).is_equal([StoryEffect.decode("shard_6"), StoryEffect.set_flag("operator")])
		assert_array(whos(play(decoding))).contains([Story.LOG])
	assert_array(GameState.decoded).is_equal(FishDb.shard_ids())
	assert_bool(GameState.flag("operator")).is_true()
	assert_str(Story.rui_chat()[0].text).contains("Operator")
	assert_array(whos(play(Story.hex_visit()))).not_contains([Story.LOG])

func test_an_early_estuary_shard_does_not_skip_telling_rui() -> void:
	GameState.talked_to["rui"] = true
	GameState.talked_to["hex"] = true
	for id in ["shard_1", "shard_2", "shard_3", "shard_4"]:
		GameState.record_catch(id, 0.3)
		play(Story.hex_visit())
	assert_array(GameState.decoded).contains(["shard_4"])
	assert_array(play(Story.rui_greeting())).is_not_empty()
	assert_bool(GameState.flag("koi_released")).is_true()
