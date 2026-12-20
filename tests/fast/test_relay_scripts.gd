extends GdUnitTestSuite
# Guards the relay script data in data/relay/: every script is well formed, and every path through every script
# reaches its end. A script that can't finish would softlock a forced call, which on a new game means the player
# never gets past it. Ported from Deadcast's tests/test_relay_scripts.gd.

const MAX_EVENTS_PER_PATH := 200

func before() -> void:
	RelayScripts.use_file(RelayScripts.DEADCAST_DATA_PATH)

func after() -> void:
	RelayScripts.use_file(RelayScripts.GAME_DATA_PATH)

func test_the_data_file_loads_scripts_and_contacts() -> void:
	assert_array(RelayScripts.all_scripts()).is_not_empty()
	assert_array(RelayScripts.contact_ids()).is_not_empty()

func test_script_ids_are_unique() -> void:
	var seen_ids: Dictionary = {}
	for relay_script in RelayScripts.all_scripts():
		assert_bool(seen_ids.has(relay_script.id)).override_failure_message("duplicate id %s" % relay_script.id).is_false()
		seen_ids[relay_script.id] = true

func test_every_script_names_a_known_contact_channel_and_trigger() -> void:
	for relay_script in RelayScripts.all_scripts():
		assert_array(RelayScripts.contact_ids()).override_failure_message("%s contact" % relay_script.id) \
			.contains([relay_script.contact])
		assert_array(RelayScripts.CHANNELS).override_failure_message("%s channel" % relay_script.id) \
			.contains([relay_script.channel])
		assert_array(RelayScripts.TRIGGERS).override_failure_message("%s trigger" % relay_script.id) \
			.contains([relay_script.trigger.moment])

func test_every_contact_says_how_it_shows_on_the_relay() -> void:
	for contact_id in RelayScripts.contact_ids():
		var display := RelayScripts.contact_display(contact_id)
		for key: String in ["caller_id", "speaker", "route", "color"]:
			assert_bool(display.has(key)).override_failure_message("%s has no %s" % [contact_id, key]).is_true()
	assert_dict(RelayScripts.contact_display("nobody")).is_empty()

func test_every_step_is_one_known_kind_with_known_actions_and_flags() -> void:
	for relay_script in RelayScripts.all_scripts():
		check_steps(relay_script.id, relay_script.steps)

func test_only_calls_can_be_forced() -> void:
	for relay_script in RelayScripts.all_scripts():
		if RelayScripts.is_forced(relay_script):
			assert_str(relay_script.channel).override_failure_message(relay_script.id).is_equal(RelayScripts.CHANNEL_CALL)

func test_scripts_that_can_go_unanswered_have_a_silent_branch_on_every_reply() -> void:
	for relay_script in RelayScripts.all_scripts():
		if RelayScripts.is_forced(relay_script):
			continue
		# Walks the unanswered path by hand: run_to_end_without_replies only logs an error when a silent branch is
		# missing, and an error log alone doesn't fail a test
		var runner := RelayRunner.new(relay_script)
		for event_count in MAX_EVENTS_PER_PATH:
			var event: Dictionary = runner.next_event()
			if event.kind == RelayRunner.EVENT_END:
				break
			if event.kind == RelayRunner.EVENT_REPLIES:
				var options: Array = event.options
				assert_str(options.back()).override_failure_message("%s replies with no silent branch" % relay_script.id) \
					.is_equal(RelayRunner.SAY_NOTHING)
				runner.choose(options.size() - 1)
		assert_bool(runner.is_finished()).override_failure_message(relay_script.id).is_true()

func test_every_path_through_every_script_reaches_the_end() -> void:
	for relay_script in RelayScripts.all_scripts():
		for flags in flag_combinations():
			var paths := walk_every_path(relay_script, flags, [])
			assert_int(paths).override_failure_message(relay_script.id).is_greater(0)

func test_every_path_says_something_from_the_contact() -> void:
	for relay_script in RelayScripts.all_scripts():
		var runner := RelayRunner.new(relay_script)
		if RelayScripts.is_forced(relay_script):
			answer_first_every_time(runner)
		else:
			runner.run_to_end_without_replies()
		var contact_lines := runner.transcript.filter(
			func(line: Dictionary) -> bool: return line.who == relay_script.contact)
		assert_int(contact_lines.size()).override_failure_message(relay_script.id).is_greater(0)

func test_find_returns_a_script_by_id_or_empty() -> void:
	assert_str(RelayScripts.find("marta_first_call").id).is_equal("marta_first_call")
	assert_dict(RelayScripts.find("no_such_script")).is_empty()

func test_the_first_call_is_forced_and_fires_on_a_new_game() -> void:
	var first_call := RelayScripts.find("marta_first_call")
	assert_bool(RelayScripts.is_forced(first_call)).is_true()
	assert_str(first_call.trigger.moment).is_equal(RelayScripts.TRIGGER_NEW_GAME)

func test_after_dive_one_opens_differently_after_a_snap() -> void:
	var after_dive := RelayScripts.find("marta_after_dive_one")
	var snapped := RelayRunner.new(after_dive, {RelayScripts.FLAG_LAST_DIVE_SNAPPED: true})
	var surfaced := RelayRunner.new(after_dive, {RelayScripts.FLAG_LAST_DIVE_SNAPPED: false})
	assert_str(snapped.next_event().text).contains("without the haul")
	assert_str(surfaced.next_event().text).is_equal("you came back. that's above average.")

# --- helpers ---

func check_steps(script_id: String, steps: Array) -> void:
	for step: Dictionary in steps:
		var kinds := ["say", "attach", "replies", "do"].filter(func(kind: String) -> bool: return step.has(kind))
		assert_int(kinds.size()).override_failure_message("%s step %s" % [script_id, step]).is_equal(1)
		if step.has("do"):
			assert_array(RelayScripts.ACTIONS).override_failure_message("%s action %s" % [script_id, step.do]) \
				.contains([step.do])
		if step.has("only_if"):
			assert_array(RelayScripts.FLAGS).override_failure_message("%s flag %s" % [script_id, step.only_if]) \
				.contains([step.only_if])
		if step.has("who"):
			assert_array(RelayScripts.contact_ids()).override_failure_message("%s who %s" % [script_id, step.who]) \
				.contains([step.who])
		if step.has("replies"):
			assert_int(step.replies.size()).override_failure_message(script_id).is_greater(0)
			for option: Dictionary in step.replies:
				assert_bool(option.has("text") and option.text != "") \
					.override_failure_message("%s reply text" % script_id).is_true()
				check_steps(script_id, option.get("then", []))
			check_steps(script_id, step.get("silent", []))

# Replays the choices so far, then branches on every option at the next reply. Returns how many complete paths
# were found; fails the test on a runaway path.
func walk_every_path(relay_script: Dictionary, flags: Dictionary, choices_so_far: Array) -> int:
	var runner := RelayRunner.new(relay_script, flags)
	var choice_index := 0
	for event_count in MAX_EVENTS_PER_PATH:
		var event: Dictionary = runner.next_event()
		if event.kind == RelayRunner.EVENT_END:
			return 1
		if event.kind != RelayRunner.EVENT_REPLIES:
			continue
		if choice_index < choices_so_far.size():
			runner.choose(choices_so_far[choice_index])
			choice_index += 1
			continue
		var paths := 0
		for option_index: int in event.options.size():
			paths += walk_every_path(relay_script, flags, choices_so_far + [option_index])
		return paths
	fail("%s path %s never ended" % [relay_script.id, choices_so_far])
	return 0

func answer_first_every_time(runner: RelayRunner) -> void:
	for event_count in MAX_EVENTS_PER_PATH:
		var event: Dictionary = runner.next_event()
		if event.kind == RelayRunner.EVENT_END:
			return
		if event.kind == RelayRunner.EVENT_REPLIES:
			runner.choose(0)

func flag_combinations() -> Array[Dictionary]:
	var combinations: Array[Dictionary] = [{}]
	for flag in RelayScripts.FLAGS:
		var with_flag: Array[Dictionary] = []
		for combination in combinations:
			var flag_on := combination.duplicate()
			flag_on[flag] = true
			var flag_off := combination.duplicate()
			flag_off[flag] = false
			with_flag.append(flag_on)
			with_flag.append(flag_off)
		combinations = with_flag
	return combinations
