extends GdUnitTestSuite
# RelayRunner steps through one relay script and hands back one event at a time. Ported from Deadcast's
# tests/test_relay_runner.gd; the fixtures here are made up, so no data file is involved.

const SCRIPT_WITH_REPLIES := {
	"id": "test_call",
	"contact": "marta",
	"channel": "call",
	"steps": [
		{"say": "first line."},
		{"replies": [
			{"text": "option one.", "then": [{"say": "after one."}]},
			{"text": "option two.", "then": [{"say": "after two."}, {"do": "accept_job"}]},
		], "silent": [{"say": "after silence."}]},
		{"say": "last line."},
	],
}

func events_until_replies_or_end(runner: RelayRunner) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	while true:
		var event: Dictionary = runner.next_event()
		events.append(event)
		if event.kind == RelayRunner.EVENT_REPLIES or event.kind == RelayRunner.EVENT_END:
			return events
	return events

func test_say_steps_come_out_in_order_spoken_by_the_script_contact() -> void:
	var runner := RelayRunner.new(SCRIPT_WITH_REPLIES)
	var first: Dictionary = runner.next_event()
	assert_str(first.kind).is_equal(RelayRunner.EVENT_SAY)
	assert_str(first.who).is_equal("marta")
	assert_str(first.text).is_equal("first line.")

func test_replies_offer_every_option_plus_say_nothing() -> void:
	var runner := RelayRunner.new(SCRIPT_WITH_REPLIES)
	var events := events_until_replies_or_end(runner)
	var replies: Dictionary = events.back()
	assert_str(replies.kind).is_equal(RelayRunner.EVENT_REPLIES)
	assert_array(replies.options).contains_exactly(["option one.", "option two.", RelayRunner.SAY_NOTHING])

func test_choosing_an_option_plays_its_branch_then_rejoins_the_script() -> void:
	var runner := RelayRunner.new(SCRIPT_WITH_REPLIES)
	events_until_replies_or_end(runner)
	runner.choose(0)
	assert_str(runner.next_event().text).is_equal("after one.")
	assert_str(runner.next_event().text).is_equal("last line.")
	assert_str(runner.next_event().kind).is_equal(RelayRunner.EVENT_END)
	assert_bool(runner.is_finished()).is_true()

func test_choosing_say_nothing_plays_the_silent_branch() -> void:
	var runner := RelayRunner.new(SCRIPT_WITH_REPLIES)
	events_until_replies_or_end(runner)
	runner.choose(2)
	assert_str(runner.next_event().text).is_equal("after silence.")

func test_do_steps_surface_as_events_and_are_collected() -> void:
	var runner := RelayRunner.new(SCRIPT_WITH_REPLIES)
	events_until_replies_or_end(runner)
	runner.choose(1)
	runner.next_event()
	var do_event: Dictionary = runner.next_event()
	assert_str(do_event.kind).is_equal(RelayRunner.EVENT_DO)
	assert_str(do_event.action).is_equal("accept_job")
	assert_array(runner.actions_taken).contains_exactly(["accept_job"])

func test_transcript_records_both_sides_with_silence_as_an_ellipsis() -> void:
	var runner := RelayRunner.new(SCRIPT_WITH_REPLIES)
	events_until_replies_or_end(runner)
	runner.choose(2)
	runner.run_to_end_without_replies()
	assert_array(runner.transcript).contains_exactly([
		{"who": "marta", "text": "first line."},
		{"who": "you", "text": "…"},
		{"who": "marta", "text": "after silence."},
		{"who": "marta", "text": "last line."},
	])

func test_next_event_repeats_the_open_replies_until_one_is_chosen() -> void:
	var runner := RelayRunner.new(SCRIPT_WITH_REPLIES)
	events_until_replies_or_end(runner)
	assert_bool(runner.is_waiting_for_reply()).is_true()
	assert_str(runner.next_event().kind).is_equal(RelayRunner.EVENT_REPLIES)

func test_run_to_end_without_replies_takes_every_silent_branch() -> void:
	var runner := RelayRunner.new(SCRIPT_WITH_REPLIES)
	runner.run_to_end_without_replies()
	assert_bool(runner.is_finished()).is_true()
	assert_array(runner.transcript).contains([{"who": "marta", "text": "after silence."}])
	assert_array(runner.actions_taken).is_empty()

func test_only_if_steps_play_when_their_flag_is_set() -> void:
	var flagged_script := {"id": "flagged", "contact": "marta", "channel": "call", "steps": [
		{"say": "you surfaced.", "only_if": "last_dive_snapped", "is": false},
		{"say": "you snapped.", "only_if": "last_dive_snapped", "is": true},
	]}
	var snapped := RelayRunner.new(flagged_script, {"last_dive_snapped": true})
	assert_str(snapped.next_event().text).is_equal("you snapped.")
	var surfaced := RelayRunner.new(flagged_script, {"last_dive_snapped": false})
	assert_str(surfaced.next_event().text).is_equal("you surfaced.")

func test_an_only_if_step_without_is_wants_the_flag_set() -> void:
	var flagged_script := {"id": "flagged", "contact": "marta", "channel": "call", "steps": [
		{"say": "only when set.", "only_if": "last_dive_snapped"},
		{"say": "always."},
	]}
	assert_str(RelayRunner.new(flagged_script).next_event().text).is_equal("always.")
	assert_str(RelayRunner.new(flagged_script, {"last_dive_snapped": true}).next_event().text).is_equal("only when set.")

func test_say_text_fills_named_values() -> void:
	var valued_script := {"id": "valued", "contact": "axiom_credit", "channel": "text", "steps": [
		{"say": "{amount}cr collected."},
	]}
	var runner := RelayRunner.new(valued_script, {}, {"amount": "10,000"})
	assert_str(runner.next_event().text).is_equal("10,000cr collected.")

func test_a_step_can_name_a_different_speaker() -> void:
	var two_voices_script := {"id": "two_voices", "contact": "marta", "channel": "call", "steps": [
		{"say": "it's me.", "who": "okeke"},
	]}
	assert_str(RelayRunner.new(two_voices_script).next_event().who).is_equal("okeke")

func test_attach_steps_are_spoken_and_marked() -> void:
	var attached_script := {"id": "attached", "contact": "marta", "channel": "text", "steps": [
		{"attach": "CASE FILE · TEST"},
	]}
	var runner := RelayRunner.new(attached_script)
	var event: Dictionary = runner.next_event()
	assert_str(event.kind).is_equal(RelayRunner.EVENT_ATTACH)
	assert_array(runner.transcript).contains_exactly([{"who": "marta", "text": "CASE FILE · TEST", "attachment": true}])

func test_a_script_with_no_steps_ends_at_once() -> void:
	var runner := RelayRunner.new({"id": "empty", "contact": "marta", "channel": "text", "steps": []})
	assert_str(runner.next_event().kind).is_equal(RelayRunner.EVENT_END)
	assert_bool(runner.is_finished()).is_true()

func test_a_reply_out_of_range_leaves_the_replies_open() -> void:
	var runner := RelayRunner.new(SCRIPT_WITH_REPLIES)
	events_until_replies_or_end(runner)
	runner.choose(-1)
	assert_bool(runner.is_waiting_for_reply()).is_true()
	runner.choose(3)  # Two options and say nothing make 0, 1 and 2
	assert_bool(runner.is_waiting_for_reply()).is_true()
	runner.choose(0)
	assert_str(runner.next_event().text).is_equal("after one.")
