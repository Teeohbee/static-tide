extends GameSuite
# The Audio autoload hearing the real ward: the fisher's footsteps ashore, the barge's engine and the winch
# while reeling. The ward never calls Audio for these; Audio finds the Walker and the Barge as they arrive.

var ward: Ward

func before_test() -> void:
	super()
	Audio.clear_cue_history()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)

func after_test() -> void:
	Audio.clear_cue_history()
	super()

# REEL open at the canal with a fish on the line ten metres out, as if it had just been hooked
func _hook_a_fish_out_in_the_canal() -> void:
	ward._start_game(true)
	ward.barge.position = WardBuilder.SPOTS.canal
	ward.open_terminal("reel")
	var session: FishingSession = ward.terminal.reel_app.session
	session.state = FishingSession.State.REELING
	session.cast_distance = 10.0
	session.distance = 10.0

# A frame at the screen, holding A to reel
func _reel_a_frame() -> void:
	var terminal_mode: TerminalMode = ward.mode_controllers[Ward.Mode.TERMINAL]
	terminal_mode.step = TerminalMode.Step.AT_THE_SCREEN
	terminal_mode.process(1.0 / 60.0, WardInput.for_frame(true, true))

func test_the_wards_barge_runs_the_engine_and_water() -> void:
	assert_object(Audio.tracked_barge).is_same(ward.barge)
	assert_bool(Audio.engine_player.playing).is_true()
	assert_bool(Audio.water_player.playing).is_true()

func test_the_fisher_steps_ashore_with_footsteps() -> void:
	ward.walker.stepped.emit()
	assert_array(Audio.cue_history).contains(["footstep"])

func test_reeling_a_fish_in_turns_the_winch() -> void:
	_hook_a_fish_out_in_the_canal()
	_reel_a_frame()
	assert_bool(Audio.winch_player.playing).is_true()

func test_the_winch_stops_once_the_catch_is_landed() -> void:
	_hook_a_fish_out_in_the_canal()
	_reel_a_frame()
	ward.terminal.reel_app.session.state = FishingSession.State.CAUGHT
	_reel_a_frame()
	for frame in 10:
		Audio._process(0.2)
	assert_bool(Audio.winch_player.playing).is_false()
