class_name FishingMode
extends WardMode
# Fishing from the barge: casting, the bite and the reel

func process(delta: float, input: WardInput) -> void:
	GameState.advance_time(delta)
	ward._fish(delta, input.act_down, input.act_pressed)
