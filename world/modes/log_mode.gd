class_name LogMode
extends WardMode
# The fish log: the stick moves through the grid; back, the fish log button or pause closes it

func process(_delta: float, input: WardInput) -> void:
	var step := 0
	if input.just_pressed("move_left"):
		step = -1
	elif input.just_pressed("move_right"):
		step = 1
	elif input.just_pressed("move_up"):
		step = -ward.fish_log.grid.columns
	elif input.just_pressed("move_down"):
		step = ward.fish_log.grid.columns
	if step != 0:
		ward.fish_log.move(step)
	if input.just_pressed("back") or input.just_pressed("fish_log") or input.just_pressed("pause"):
		ward.fish_log.visible = false
		Audio.play_cue("ui_move")
		ward._resume_free()
