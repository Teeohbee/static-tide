class_name MenuMode
extends WardMode
# A menu (see world/menus/): up and down move, left and right turn tabs, act picks, back or pause goes back

func process(_delta: float, input: WardInput) -> void:
	if ward.remap_capture.busy():
		if ward.current_menu is RemapMenu:
			ward.current_menu.tick()
		return
	if input.just_pressed("move_up"):
		ward.menu.move(-1)
	elif input.just_pressed("move_down"):
		ward.menu.move(1)
	elif input.just_pressed("move_left"):
		ward.current_menu.tab(-1)
	elif input.just_pressed("move_right"):
		ward.current_menu.tab(1)
	elif input.act_pressed:
		ward.menu.pick()
	elif input.just_pressed("back") or input.just_pressed("pause"):
		ward._close_menu()
