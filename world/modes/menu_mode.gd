class_name MenuMode
extends ZoneMode
# A menu (see world/menus/): up and down move, left and right turn tabs, act picks, back or pause goes back

func process(_delta: float, input: WardInput) -> void:
	if zone.remap_capture.busy():
		if zone.current_menu is RemapMenu:
			zone.current_menu.tick()
		return
	if input.just_pressed("move_up"):
		zone.menu.move(-1)
	elif input.just_pressed("move_down"):
		zone.menu.move(1)
	elif input.just_pressed("move_left"):
		zone.current_menu.tab(-1)
	elif input.just_pressed("move_right"):
		zone.current_menu.tab(1)
	elif input.act_pressed:
		zone.menu.pick()
	elif input.just_pressed("back") or input.just_pressed("pause"):
		zone._close_menu()
