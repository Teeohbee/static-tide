class_name TerminalMode
extends WardMode
# At the terminal: the controls are the terminal's. Up and down move its focus, act opens, and back (or pause)
# hands the controls back to the barge. Time passes, as it does fishing.

func enter() -> void:
	ward.terminal.wake()

func exit() -> void:
	ward.terminal.sleep()

func process(delta: float, input: WardInput) -> void:
	GameState.advance_time(delta)
	if input.just_pressed("move_up"):
		ward.terminal.move(-1)
		Audio.play_cue("ui_move")
	elif input.just_pressed("move_down"):
		ward.terminal.move(1)
		Audio.play_cue("ui_move")
	elif input.act_pressed:
		ward.terminal.pick()
		Audio.play_cue("ui_select")
	elif input.just_pressed("back") or input.just_pressed("pause"):
		Audio.play_cue("ui_move")
		ward._resume_free()
