extends GdUnitTestSuite

const POOL := [{"id": "ledger", "kind": "salvage", "title": "Tram depot ledger", "words": [], "credits": 40, "profile": "steady"}]

func _trace() -> TraceView:
	var view: TraceView = auto_free(TraceView.new())
	view.app = TraceApp.new(DiveSession.new("drain", POOL, {}, 2, "normal", HaulSim.ParkMiller.new(7)))
	return view

func test_the_smallest_terminal_type_is_16_px_at_800p() -> void:
	for size: int in [TerminalStyle.SIZE_AMBIENT, TerminalStyle.SIZE_BODY, TerminalStyle.SIZE_VALUE]:
		assert_int(size).is_greater_equal(16)
	assert_int(TerminalScreen.SCREEN_SIZE.y).is_equal(800)

func _assert_prompts_are_glyphs(prompts: Array) -> void:
	assert_array(prompts).is_not_empty()
	for pair: Array in prompts:
		assert_bool(InputGlyphs.ACTIONS_FOR_BUTTON_LABEL.has(pair[0])).override_failure_message(str(pair)).is_true()

func test_the_trace_names_its_buttons_as_glyphs_not_text() -> void:
	var view := _trace()
	_assert_prompts_are_glyphs(view.prompts())
	for line in view.status_lines():
		for typed: String in ["A:", "B:", "Press A", "Hold A", "press A"]:
			assert_str(line).not_contains(typed)
	view.app.dive.begin_haul()
	view.app.screen = TraceApp.Screen.HAULING
	_assert_prompts_are_glyphs(view.prompts())
	for line in view.status_lines():
		assert_str(line).not_contains("Hold A")

func test_the_board_and_relay_name_their_buttons_as_glyphs() -> void:
	var board: BoardView = auto_free(BoardView.new())
	board.app = BoardApp.new({}, [])
	_assert_prompts_are_glyphs(board.prompts())
	var relay: RelayView = auto_free(RelayView.new())
	var no_scripts: Array[Dictionary] = []
	relay.app = RelayApp.new(GameRelayState.new(), no_scripts, {})
	_assert_prompts_are_glyphs(relay.prompts())

func test_every_row_of_the_board_offers_the_records() -> void:
	var board: BoardView = auto_free(BoardView.new())
	var jobs := {}
	JobBook.open_job(jobs, "job_1")
	board.app = BoardApp.new(jobs, [])
	for row: int in [BoardApp.JOB_ROW, 0, board.app.check_row()]:
		board.app.row = row
		assert_array(board.prompts()).contains([["Y", "Records"]])

func test_each_view_draws_its_prompts_on_a_prompt_bar() -> void:
	for view: Control in [TraceView.new(), BoardView.new(), RelayView.new()]:
		auto_free(view)
		assert_object(view.prompt_bar).is_instanceof(PromptBar)
