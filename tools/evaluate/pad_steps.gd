class_name PadSteps
extends RefCounted
# Works a pad by what's printed on it, so whoever asks needn't be told what anything does

const BUTTONS := {
	"a": JOY_BUTTON_A, "b": JOY_BUTTON_B, "x": JOY_BUTTON_X, "y": JOY_BUTTON_Y, "lb": JOY_BUTTON_LEFT_SHOULDER, "rb": JOY_BUTTON_RIGHT_SHOULDER,
	"menu": JOY_BUTTON_START, "view": JOY_BUTTON_BACK, "left stick in": JOY_BUTTON_LEFT_STICK, "right stick in": JOY_BUTTON_RIGHT_STICK,
	"d-pad up": JOY_BUTTON_DPAD_UP, "d-pad down": JOY_BUTTON_DPAD_DOWN, "d-pad left": JOY_BUTTON_DPAD_LEFT, "d-pad right": JOY_BUTTON_DPAD_RIGHT,
}
const PUSHES := {
	"lt": [JOY_AXIS_TRIGGER_LEFT, 1.0], "rt": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
	"left stick left": [JOY_AXIS_LEFT_X, -1.0], "left stick right": [JOY_AXIS_LEFT_X, 1.0], "left stick up": [JOY_AXIS_LEFT_Y, -1.0], "left stick down": [JOY_AXIS_LEFT_Y, 1.0],
	"right stick left": [JOY_AXIS_RIGHT_X, -1.0], "right stick right": [JOY_AXIS_RIGHT_X, 1.0], "right stick up": [JOY_AXIS_RIGHT_Y, -1.0], "right stick down": [JOY_AXIS_RIGHT_Y, 1.0],
}
const ALSO := {"l1": "lb", "r1": "rb", "l2": "lt", "r2": "rt", "l3": "left stick in", "r3": "right stick in", "start": "menu", "select": "view"}  # A Deck's names, as the game draws them
const MOST := 5
const LONGEST := 6.0  # Seconds
const TAP := 0.1
const REST := 0.25  # Between one step and the next

var steps: Array[Dictionary] = []  # {hold: names, seconds}
var refused: Array[String] = []  # What there's no such button for
var _left := 0.0
var _resting := 0.0
var _down: Array = []

func ask(wanted: Variant) -> void:
	stop()
	refused.clear()
	for step: Variant in (wanted as Array).slice(0, MOST) if wanted is Array else []:
		if not step is Dictionary:
			continue
		var named: Variant = step.get("hold", [])
		var hold := []
		for it: Variant in named if named is Array else [named]:
			var button := str(it).to_lower().strip_edges()
			button = ALSO.get(button, button)
			if BUTTONS.has(button) or PUSHES.has(button):
				hold.append(button)
			else:
				refused.append(str(it))
		var seconds: Variant = step.get("seconds", TAP)
		steps.append({"hold": hold, "seconds": clampf(seconds if seconds is float or seconds is int else TAP, TAP, LONGEST)})

func is_busy() -> bool:
	return not (steps.is_empty() and _down.is_empty() and _left <= 0.0)

func tick(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_let_go()
			_resting = REST
		return
	_resting -= delta
	if _resting > 0.0 or steps.is_empty():
		return
	var step: Dictionary = steps.pop_front()
	_left = step.seconds
	_down = step.hold
	for button: String in _down:
		_send(button, true)

func stop() -> void:
	steps.clear()
	_let_go()
	_left = 0.0
	_resting = 0.0

func _let_go() -> void:
	for button: String in _down:
		_send(button, false)
	_down = []

static func _send(button: String, is_down: bool) -> void:
	if BUTTONS.has(button):
		var press := InputEventJoypadButton.new()
		press.button_index = BUTTONS[button]
		press.pressed = is_down
		Input.parse_input_event(press)
		return
	var push := InputEventJoypadMotion.new()
	push.axis = PUSHES[button][0]
	push.axis_value = PUSHES[button][1] * float(is_down)
	Input.parse_input_event(push)
