extends GameSuite
# The story of the slice plays through from first meeting to the Ghost Koi.

func whos(lines: Array) -> Array:
	return lines.map(func(l): return l.who)

func test_first_visits_introduce_the_locals() -> void:
	assert_array(Story.rui_greeting()).is_not_empty()
	assert_array(Story.rui_greeting()).is_empty()  # Only once
	var hex := Story.hex_visit()
	assert_str(hex[0].who).is_equal(Story.HEX)
	assert_str(hex[-1].text).contains("canal")

func test_hex_decodes_one_shard_a_visit_in_order() -> void:
	GameState.talked_to["hex"] = true
	GameState.record_catch("shard_1", 0.3)
	GameState.record_catch("shard_2", 0.2)
	assert_array(whos(Story.hex_visit())).contains([Story.LOG])
	assert_array(GameState.decoded).is_equal(["shard_1"])
	Story.hex_visit()
	assert_array(GameState.decoded).is_equal(["shard_1", "shard_2"])
	assert_array(whos(Story.hex_visit())).not_contains([Story.LOG])

func test_telling_rui_releases_the_koi_and_catching_it_ends_the_slice() -> void:
	GameState.talked_to["rui"] = true
	GameState.talked_to["hex"] = true
	for id in ["shard_1", "shard_2", "shard_3"]:
		GameState.record_catch(id, 0.3)
		Story.hex_visit()
	assert_bool(GameState.flag("koi_released")).is_false()
	assert_array(Story.rui_greeting()).is_not_empty()
	assert_bool(GameState.flag("koi_released")).is_true()
	assert_array(FishDb.candidates("canal", 22.0, GameState.caught, GameState.flags).map(func(f): return f.id)).contains(["ghost_koi"])
	assert_array(Story.rui_greeting()).is_empty()
	GameState.record_catch("ghost_koi", 4.0)
	assert_array(Story.rui_greeting()).is_not_empty()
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
		Story.hex_visit()
	Story.rui_greeting()
	GameState.record_catch("ghost_koi", 4.0)
	Story.rui_greeting()
	# Hex points the way down the Washline Cut, and the shards come at the arcade, the gate and the light
	assert_str(Story.hex_visit()[-1].text).contains("Sunken Arcade")
	assert_array(FishDb.candidates("arcade", 12.0, GameState.caught, GameState.flags).map(func(f): return f.id)).contains(["shard_4"])
	for spot_shard in [["arcade", "shard_4"], ["floodgate", "shard_5"], ["estuary", "shard_6"]]:
		assert_bool(FishDb.spot_has_waiting_shard(spot_shard[0], 12.0, GameState.caught, GameState.flags)).override_failure_message(spot_shard[1]).is_true()
		GameState.record_catch(spot_shard[1], 0.5)
		assert_array(whos(Story.hex_visit())).contains([Story.LOG])
	assert_array(GameState.decoded).is_equal(FishDb.shard_ids())
	assert_bool(GameState.flag("operator")).is_true()
	assert_str(Story.rui_chat()[0].text).contains("Operator")
	assert_array(whos(Story.hex_visit())).not_contains([Story.LOG])

func test_an_early_estuary_shard_does_not_skip_telling_rui() -> void:
	GameState.talked_to["rui"] = true
	GameState.talked_to["hex"] = true
	for id in ["shard_1", "shard_2", "shard_3", "shard_4"]:
		GameState.record_catch(id, 0.3)
		Story.hex_visit()
	assert_array(GameState.decoded).contains(["shard_4"])
	assert_array(Story.rui_greeting()).is_not_empty()
	assert_bool(GameState.flag("koi_released")).is_true()
