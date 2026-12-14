class_name TitleMode
extends WardMode
# The title screen: up and down move through its rows, act presses start and then picks, back
# steps out of the start-over question

func process(_delta: float, input: WardInput) -> void:
	if input.just_pressed("move_up"):
		ward.title.move(-1)
	elif input.just_pressed("move_down"):
		ward.title.move(1)
	elif input.act_pressed:
		ward.title.press()
	elif input.just_pressed("back"):
		ward.title_back()
