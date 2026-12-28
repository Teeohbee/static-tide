class_name Pad
extends RefCounted
# A pad's buttons and sticks by what they do, sent as real events and looked up afresh, so moved buttons still work

const TAP := 0.1  # Seconds down
const REST := 0.25  # And up between taps

var _held := {}  # Action -> how far
var _down := ""  # The tap that's going on
var _since := REST

func hold(action: String, amount := 1.0) -> void:
	if is_equal_approx(_held.get(action, 0.0), amount):
		return
	_held[action] = amount
	_send(action, amount, true)

func let_go() -> void:
	for action: String in _held.keys():
		hold(action, 0.0)
	if _down != "":
		_send(_down, 0.0, false)
		_down = ""

func tick(delta: float) -> void:
	_since += delta
	if _down != "" and _since > TAP:
		_send(_down, 0.0, false)
		_down = ""
		_since = 0.0

# Taps once the last tap is over. True if it did.
func tap(action: String) -> bool:
	if _down != "" or _since < REST:
		return false
	_down = action
	_since = 0.0
	_send(action, 1.0, false)
	return true

# Lets go of one way before pushing the other: they share an axis
func push(right: float, down: float) -> void:
	var pushes := [["move_right", right], ["move_left", -right], ["move_down", down], ["move_up", -down]]
	pushes.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	for way: Array in pushes:
		hold(way[0], maxf(way[1], 0.0))

static func _send(action: String, amount: float, by_stick: bool) -> void:
	var found: InputEvent = null
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadMotion and (by_stick or found == null) or event is InputEventJoypadButton and (not by_stick or found == null):
			found = event
	if found is InputEventJoypadMotion:
		var motion := InputEventJoypadMotion.new()
		motion.axis = (found as InputEventJoypadMotion).axis
		motion.axis_value = signf((found as InputEventJoypadMotion).axis_value) * amount
		Input.parse_input_event(motion)
	elif found is InputEventJoypadButton:
		var button := InputEventJoypadButton.new()
		button.button_index = (found as InputEventJoypadButton).button_index
		button.pressed = amount > 0.5
		Input.parse_input_event(button)
