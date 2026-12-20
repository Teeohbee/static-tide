extends GameSuite
# Marta, the fixer, joins over the relay once job 1 is told, and later jobs arrive through her calls: a relay step
# can open a job. Okeke's trader voice folds into Hex.

const JOB_CALL := {"id": "test_job_call", "contact": "marta", "channel": "call",
	"trigger": {"moment": "hub_arrival"}, "steps": [
		{"say": "work for you."},
		{"do": "open_job", "job": "job_1"},
		{"say": "it's on your board."},
	]}

func before() -> void:
	RelayScripts.use_file(RelayScripts.GAME_DATA_PATH)

func ids(relay_scripts: Array[Dictionary]) -> Array[String]:
	var script_ids: Array[String] = []
	for relay_script in relay_scripts:
		script_ids.append(relay_script.id)
	return script_ids

func scripts(list: Array) -> Array[Dictionary]:
	var typed: Array[Dictionary] = []
	typed.assign(list)
	return typed

# --- the rules ---

func test_a_hub_call_can_wait_for_a_story_flag() -> void:
	var waiting := {"id": "waits", "contact": "marta", "channel": "call",
		"trigger": {"moment": "hub_arrival", "after_flag": "job_1_told"}, "steps": [{"say": "hello."}]}
	var state := FakeRelayState.new()
	var director := RelayDirector.new(state, scripts([waiting]))
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	state.flags_set.append("job_1_told")
	assert_str(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).get("id", "")).is_equal("waits")

func test_an_open_job_step_names_its_job() -> void:
	var runner := RelayRunner.new(JOB_CALL)
	runner.next_event()
	var event := runner.next_event()
	assert_str(event.kind).is_equal(RelayRunner.EVENT_DO)
	assert_str(event.action).is_equal(RelayScripts.ACTION_OPEN_JOB)
	assert_str(event.job).is_equal("job_1")

func test_the_relay_app_hands_out_the_job_a_call_offers() -> void:
	var app := RelayApp.new(FakeRelayState.new(), scripts([JOB_CALL]))
	var offered: Array[String] = []
	app.job_offered.connect(func(job_id: String) -> void: offered.append(job_id))
	app.start()
	assert_array(offered).is_empty()  # Still on the first line
	app.press_act()
	assert_array(offered).contains_exactly(["job_1"])
	assert_str(app.lines[-1].text).is_equal("it's on your board.")

func test_a_job_offered_on_the_relay_opens_in_the_job_book() -> void:
	var screen: TerminalScreen = auto_free(TerminalScreen.new())
	add_child(screen)
	screen.offer_job("job_1")
	assert_str(JobBook.state(GameState.jobs, "job_1")).is_equal(JobBook.OPEN)

func test_an_unknown_job_is_never_opened() -> void:
	assert_bool(GameState.offer_job("job_nope")).is_false()
	assert_bool(GameState.jobs.has("job_nope")).is_false()
	assert_bool(GameState.jobs.has("")).is_false()

func test_the_console_shows_a_waiting_call_as_soon_as_the_game_changes() -> void:
	var screen: TerminalScreen = auto_free(TerminalScreen.new())
	add_child(screen)
	var relay_row: Label = screen.app_rows[TerminalScreen.APPS.find_custom(func(app: Dictionary) -> bool: return app.id == "relay")]
	assert_str(relay_row.text).ends_with("READY")
	GameState.flags["job_1_told"] = true
	GameState.changed.emit()
	assert_str(relay_row.text).ends_with("1 NEW")

# --- Static Tide's own relay lines ---

func test_marta_is_on_the_relay_with_her_face() -> void:
	var marta := RelayScripts.contact_display("marta")
	assert_str(marta.get("speaker", "")).is_equal("marta")
	assert_str(RelayView.portrait_for(marta)).is_equal("marta")

func test_every_relay_script_is_well_formed() -> void:
	var job_ids := JobBook.job_ids()
	for relay_script in RelayScripts.all_scripts():
		var where: String = relay_script.get("id", "?")
		assert_bool(RelayScripts.contact_ids().has(relay_script.contact)).override_failure_message(where).is_true()
		assert_bool(RelayScripts.CHANNELS.has(relay_script.channel)).override_failure_message(where).is_true()
		assert_bool(RelayScripts.TRIGGERS.has(relay_script.trigger.moment)).override_failure_message(where).is_true()
		for step: Dictionary in relay_script.steps:
			if step.has("do"):
				assert_bool(RelayScripts.ACTIONS.has(step.do)).override_failure_message(where).is_true()
				if step.do == RelayScripts.ACTION_OPEN_JOB:
					assert_bool(job_ids.has(step.get("job", ""))).override_failure_message(where).is_true()

func test_marta_rings_once_job_1_is_told_and_not_before() -> void:
	var director := RelayDirector.new(GameRelayState.new(), RelayScripts.all_scripts())
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()
	GameState.flags["job_1_told"] = true
	var incoming_call := director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)
	assert_str(incoming_call.get("id", "")).is_equal("marta_hello")
	GameState.mark_relay_played(incoming_call.id)
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()  # Nothing more today
	GameState.day += 1
	assert_str(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL).get("id", "")).is_equal("marta_job_2")  # Then work
	GameState.mark_relay_played("marta_job_2")
	assert_dict(director.due_call(RelayScripts.TRIGGER_HUB_ARRIVAL)).is_empty()

func test_marta_speaks_lower_case_and_never_of_debt() -> void:
	for relay_script in RelayScripts.all_scripts():
		if relay_script.contact != "marta":
			continue
		var runner := RelayRunner.new(relay_script)
		runner.run_to_end_without_replies()
		for line in runner.transcript:
			if line.who == "marta":
				assert_str(line.text).is_equal(line.text.to_lower())
				assert_str(line.text).not_contains("debt")

func test_the_terminal_says_when_a_call_is_waiting() -> void:
	assert_str(TerminalScreen.relay_row_status(0)).is_equal("READY")
	assert_str(TerminalScreen.relay_row_status(1)).is_equal("1 NEW")
	assert_str(TerminalScreen.relay_row_status(3)).is_equal("3 NEW")

# --- Okeke in Hex ---

func test_hex_has_a_traders_saying_when_there_is_nothing_to_decode() -> void:
	GameState.talked_to["hex"] = true
	var lines := Story.hex_visit().lines
	assert_str(lines[0].text).starts_with("Nothing on the bench.")
	assert_int(lines.size()).is_equal(2)
	assert_bool(Story.HEX_SAYINGS.has(lines[1].text)).is_true()
