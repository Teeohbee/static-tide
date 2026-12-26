class_name HintMode
extends ZoneMode
# A first-time hint card is up: the world waits, and act or back puts the card away

func process(_delta: float, input: WardInput) -> void:
	if input.act_pressed or input.just_pressed("back"):
		put_away()

func put_away() -> void:
	zone.hint_card.dismiss()
	zone._resume_free()
