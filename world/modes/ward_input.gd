class_name WardInput
extends RefCounted
# What the player is pressing this frame, for the ward's modes. Act is tracked by hand so a press counts once,
# on the frame it goes down, however long it's held.

var act_down := false  # Held this frame
var act_pressed := false  # Went down this frame

static func for_frame(act_down_now: bool, act_down_last_frame: bool) -> WardInput:
	var input := WardInput.new()
	input.act_down = act_down_now
	input.act_pressed = act_down_now and not act_down_last_frame
	return input

func just_pressed(action: String) -> bool:
	return Input.is_action_just_pressed(action)

func stick() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")
