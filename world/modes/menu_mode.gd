class_name MenuMode
extends WardMode
# A menu (see world/menus/): up and down move, act picks, back or pause goes back

func process(_delta: float, input: WardInput) -> void:
	if input.just_pressed("move_up"):
		ward.menu.move(-1)
	elif input.just_pressed("move_down"):
		ward.menu.move(1)
	elif input.act_pressed:
		ward.menu.pick()
	elif input.just_pressed("back") or input.just_pressed("pause"):
		ward._close_menu()
