class_name WardInput
extends RefCounted
# What the player is pressing this frame, for the ward's modes. Act is tracked by hand so a press counts once,
# on the frame it goes down, however long it's held.

const STICK_DEADZONE := 0.15  # Lighter than the actions' own 0.3, which menus, the reel and a fight's steer keep
const STICK_CURVE := 1.6

var act_down := false  # Held this frame
var act_pressed := false  # Went down this frame
var buffered: Array[String] = []  # A press made while a transition hid the screen, arriving now

static func for_frame(act_down_now: bool, act_down_last_frame: bool) -> WardInput:
	var input := WardInput.new()
	input.act_down = act_down_now
	input.act_pressed = act_down_now and not act_down_last_frame
	return input

func just_pressed(action: String) -> bool:
	return Input.is_action_just_pressed(action) or action in buffered

func with_buffered(presses: Array[String]) -> WardInput:
	buffered = presses
	if "act" in presses:
		act_pressed = true
	return self

func stick() -> Vector2:
	return shaped(Input.get_vector("move_left", "move_right", "move_up", "move_down", STICK_DEADZONE))

# -1 left to 1 right
func rudder() -> float:
	var push := Input.get_action_raw_strength("move_right") - Input.get_action_raw_strength("move_left")
	return shaped(Vector2(signf(push) * inverse_lerp(STICK_DEADZONE, 1.0, maxf(absf(push), STICK_DEADZONE)), 0)).x

# -1 astern to 1 ahead
func throttle() -> float:
	return Input.get_axis("astern", "throttle")

# The right stick: x right, y up
func look() -> Vector2:
	return shaped(Input.get_vector("look_left", "look_right", "look_down", "look_up", STICK_DEADZONE))

# The response curve: a small push gives a small, fine movement, full tilt is still full, and the direction stays
static func shaped(raw: Vector2) -> Vector2:
	var tilt := minf(raw.length(), 1.0)
	if tilt == 0.0:
		return Vector2.ZERO
	return raw.normalized() * pow(tilt, STICK_CURVE)
