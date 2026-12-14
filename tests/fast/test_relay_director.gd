extends GdUnitTestSuite
# RelayDirector decides which relay scripts are due at a moment, reading the game only through a RelayState (here
# a FakeRelayState). Ported from Deadcast's tests/test_relay_director.gd and tests/test_marta_beats.gd, against
# the placeholder scripts in data/relay/deadcast_scripts.json.

const OPENING_SCRIPTS: Array[String] = ["marta_first_call", "axiom_mortgage_notice", "marta_after_dive_one"]

func before() -> void:
	RelayScripts.use_file(RelayScripts.DEADCAST_DATA_PATH)

func after() -> void:
	RelayScripts.use_file(RelayScripts.GAME_DATA_PATH)

var state: FakeRelayState
var director: RelayDirector

func before_test() -> void:
	state = FakeRelayState.new()
	director = RelayDirector.new(state, RelayScripts.all_scripts())

func ids(relay_scripts: Array[Dictionary]) -> Array[String]:
	var script_ids: Array[String] = []
	for relay_script in relay_scripts:
		script_ids.append(relay_script.id)
	return script_ids

func due_text_ids_on_hub_arrival() -> Array[String]:
	return ids(director.due_texts(RelayScripts.TRIGGER_HUB_ARRIVAL))

func play_the_opening() -> void:
	for script_id in OPENING_SCRIPTS:
		state.mark_played(script_id)

# --- new game ---

func test_a_new_game_rings_the_first_call() -> void:
	assert_str(director.due_call(RelayScripts.TRIGGER_NEW_GAME).id).is_equal("marta_first_call")

func test_a_new_game_delivers_the_axiom_mortgage_notice() -> void:
	assert_array(ids(director.due_texts(RelayScripts.TRIGGER_NEW_GAME))).contains_exactly(["axiom_mortgage_notice"])

func test_an_unfinished_first_call_rings_again_on_arriving_at_the_hub() -> void:
	assert_str(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).id).is_equal("marta_first_call")

func test_a_played_first_call_never_rings_again() -> void:
	state.mark_played("marta_first_call")
	assert_dict(director.due_call(RelayScripts.TRIGGER_NEW_GAME)).is_empty()
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()

# --- hub arrival ---

func test_the_dive_one_call_waits_for_the_first_dive() -> void:
	state.mark_played("marta_first_call")
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	state.runs = 1
	assert_str(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).id).is_equal("marta_after_dive_one")

func test_a_hub_call_that_was_missed_still_comes_on_a_later_run() -> void:
	state.mark_played("marta_first_call")
	state.runs = 3
	assert_str(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).id).is_equal("marta_after_dive_one")

func test_the_forced_call_comes_before_any_other_call_due_at_the_same_time() -> void:
	state.runs = 1
	assert_str(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).id).is_equal("marta_first_call")

func test_the_recovery_warning_waits_for_pressure() -> void:
	play_the_opening()
	state.runs = 2
	state.pressure = 3
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	state.pressure = 4
	assert_str(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).id).is_equal("marta_recovery_warning")

# --- tabs ---

func test_okeke_calls_the_first_time_vendors_opens() -> void:
	state.mark_played("marta_first_call")
	assert_str(director.due_call(RelayScripts.TRIGGER_TAB_OPENED, "vendors").id).is_equal("okeke_intro_call")
	state.mark_played("okeke_intro_call")
	assert_dict(director.due_call(RelayScripts.TRIGGER_TAB_OPENED, "vendors")).is_empty()

func test_other_tabs_ring_nothing() -> void:
	state.mark_played("marta_first_call")
	assert_dict(director.due_call(RelayScripts.TRIGGER_TAB_OPENED, "workshop")).is_empty()

func test_a_tab_call_doesnt_ring_on_hub_arrival() -> void:
	state.mark_played("marta_first_call")
	state.mark_played("marta_after_dive_one")
	state.runs = 4
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()

# --- story beats (Deadcast's test_marta_beats.gd) ---

func test_the_five_dives_text_arrives_from_run_five() -> void:
	play_the_opening()
	state.runs = 4
	assert_array(due_text_ids_on_hub_arrival()).not_contains(["marta_beat_five_dives"])
	state.runs = 5
	assert_array(due_text_ids_on_hub_arrival()).contains(["marta_beat_five_dives"])

func test_the_shard_text_waits_until_the_exchange_has_been_fished() -> void:
	play_the_opening()
	state.runs = 3
	assert_array(due_text_ids_on_hub_arrival()).not_contains(["marta_beat_exchange_shard"])
	state.fished_zone_ids.append("exchange")
	assert_array(due_text_ids_on_hub_arrival()).contains(["marta_beat_exchange_shard"])

func test_the_archive_text_waits_for_an_axiom_dive() -> void:
	play_the_opening()
	state.runs = 6
	state.fished_zone_ids.append("district7")
	assert_array(due_text_ids_on_hub_arrival()).not_contains(["marta_beat_archive_moved"])
	state.fished_zone_ids.append("axiom")
	assert_array(due_text_ids_on_hub_arrival()).contains(["marta_beat_archive_moved"])

func test_the_transponder_call_rings_from_run_eight() -> void:
	play_the_opening()
	state.runs = 8
	assert_str(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).id).is_equal("marta_beat_transponder")

func test_the_offer_rings_after_the_transponder_has_been_heard() -> void:
	play_the_opening()
	state.runs = 12
	state.mark_played("marta_beat_transponder")
	assert_str(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).id).is_equal("marta_beat_the_offer")

func test_victory_rings_marta_once_the_account_is_closed() -> void:
	play_the_opening()
	state.runs = 2
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	state.won = true
	assert_str(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).id).is_equal("marta_victory_call")

func test_each_beat_fires_once() -> void:
	play_the_opening()
	state.runs = 5
	state.mark_played("marta_beat_five_dives")
	assert_array(due_text_ids_on_hub_arrival()).not_contains(["marta_beat_five_dives"])

# --- scripts passed in ---

func test_the_director_offers_only_the_scripts_it_was_given_in_their_order() -> void:
	var fixture_scripts: Array[Dictionary] = [
		{"id": "second_text", "contact": "marta", "channel": "text", "trigger": {"moment": "new_game"}, "steps": []},
		{"id": "first_text", "contact": "marta", "channel": "text", "trigger": {"moment": "new_game"}, "steps": []},
	]
	var fixture_director := RelayDirector.new(state, fixture_scripts)
	assert_array(ids(fixture_director.due_texts(RelayScripts.TRIGGER_NEW_GAME))).contains_exactly(["second_text", "first_text"])
	assert_dict(fixture_director.due_call(RelayScripts.TRIGGER_NEW_GAME)).is_empty()

func test_a_far_call_waits_for_an_antenna_that_reaches_it() -> void:
	var far_call: Dictionary = {"id": "far_call", "contact": "tidewarden", "channel": RelayScripts.CHANNEL_CALL,
		"trigger": {"moment": RelayScripts.TRIGGER_HUB_ARRIVAL, "min_antenna": 1}, "steps": []}
	var far_director := RelayDirector.new(state, [far_call] as Array[Dictionary])
	assert_dict(far_director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	state.antenna = 1
	assert_str(far_director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).id).is_equal("far_call")

func test_a_call_can_wait_for_another_to_be_heard() -> void:
	var second_call: Dictionary = {"id": "second_call", "contact": "marta", "channel": RelayScripts.CHANNEL_CALL,
		"trigger": {"moment": RelayScripts.TRIGGER_HUB_ARRIVAL, "after_script": "first_call"}, "steps": []}
	var second_director := RelayDirector.new(state, [second_call] as Array[Dictionary])
	assert_dict(second_director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	state.mark_played("first_call")
	assert_str(second_director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).id).is_equal("second_call")

func test_a_call_can_wait_a_day_after_another() -> void:
	var next_day_call: Dictionary = {"id": "next_day_call", "contact": "marta", "channel": RelayScripts.CHANNEL_CALL,
		"trigger": {"moment": RelayScripts.TRIGGER_HUB_ARRIVAL, "after_script": "first_call", "days_after_script": 1},
		"steps": []}
	var next_day_director := RelayDirector.new(state, [next_day_call] as Array[Dictionary])
	state.day = 4
	state.mark_played("first_call")
	assert_dict(next_day_director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	state.day = 5
	assert_str(next_day_director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).id).is_equal("next_day_call")

func test_a_call_can_wait_for_several_story_flags() -> void:
	var paired_call: Dictionary = {"id": "paired_call", "contact": "marta", "channel": RelayScripts.CHANNEL_CALL,
		"trigger": {"moment": RelayScripts.TRIGGER_HUB_ARRIVAL, "after_flags": ["first_told", "second_told"]}, "steps": []}
	var paired_director := RelayDirector.new(state, [paired_call] as Array[Dictionary])
	state.flags_set.append("second_told")
	assert_dict(paired_director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	state.flags_set.append("first_told")
	assert_str(paired_director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).id).is_equal("paired_call")
