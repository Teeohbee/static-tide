class_name CardMode
extends WardMode
# The catch card over the water: act or back puts it away and fishing carries on

const IGNORE_PRESSES_SECONDS := 0.4  # So a press meant for the reel doesn't skip the card

func process(_delta: float, input: WardInput) -> void:
	if (input.act_pressed or input.just_pressed("back")) and ward.card._time > IGNORE_PRESSES_SECONDS:
		ward.card.visible = false
		Audio.play_cue("ui_select")
		ward.fishing.resume()
