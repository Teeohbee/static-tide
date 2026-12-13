class_name WalkMode
extends WardMode
# Walking the quays ashore

func process(delta: float, input: WardInput) -> void:
	GameState.advance_time(delta)
	ward._walk(delta, input.act_pressed)
