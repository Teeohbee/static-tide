class_name HintMode
extends WardMode
# A first-time hint card is up: the world waits, and act or back puts the card away

func process(_delta: float, input: WardInput) -> void:
	if input.act_pressed or input.just_pressed("back"):
		put_away()

func put_away() -> void:
	ward.hint_card.dismiss()
	ward._resume_free()
