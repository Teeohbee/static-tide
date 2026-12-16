class_name InputRemap
extends RefCounted
# Rebinding the controls: each action's first pad button and first key can be changed, a binding another action
# holds swaps with it, and reset goes back to project.godot's map. Sticks and triggers stay as they are.
# GameSettings keeps the changes; the ward applies them at start.

const ACTIONS := {
	"act": "Act / choose",
	"back": "Back",
	"reel": "Reel",
	"rest": "Rest",
	"fish_log": "Fish log",
	"pause": "Pause",
	"move_up": "Move up",
	"move_down": "Move down",
	"move_left": "Move left",
	"move_right": "Move right",
	"look_left": "Look left",
	"look_right": "Look right",
}
const PAD_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "VIEW",
	JOY_BUTTON_START: "MENU", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_DPAD_UP: "UP",
	JOY_BUTTON_DPAD_DOWN: "DOWN", JOY_BUTTON_DPAD_LEFT: "LEFT", JOY_BUTTON_DPAD_RIGHT: "RIGHT",
}

static func pad_button(action: String) -> int:
	var event := _first(InputMap.action_get_events(action), "InputEventJoypadButton")
	return (event as InputEventJoypadButton).button_index if event else -1

static func key(action: String) -> int:
	var event := _first(InputMap.action_get_events(action), "InputEventKey")
	return (event as InputEventKey).physical_keycode if event else 0

static func default_pad_button(action: String) -> int:
	var event := _first(_defaults(action), "InputEventJoypadButton")
	return (event as InputEventJoypadButton).button_index if event else -1

static func default_key(action: String) -> int:
	var event := _first(_defaults(action), "InputEventKey")
	return (event as InputEventKey).physical_keycode if event else 0

static func pad_name(button: int) -> String:
	return PAD_NAMES.get(button, "-" if button < 0 else "PAD %d" % button)

static func bind_pad(action: String, button: int) -> void:
	_bind(action, _pad_event(button), _pad_event(pad_button(action)) if pad_button(action) >= 0 else null)

static func bind_key(action: String, keycode: int) -> void:
	_bind(action, _key_event(keycode), _key_event(key(action)) if key(action) != 0 else null)

# Gives action the binding; whoever held it gets action's old one, or loses it if there was none
static func _bind(action: String, event: InputEvent, old: InputEvent) -> void:
	for other in ACTIONS:
		if other == action:
			continue
		for held in InputMap.action_get_events(other):
			if held.is_match(event, true):
				InputMap.action_erase_event(other, held)
				if old:
					_set_first(other, old)
	_set_first(action, event)

static func _set_first(action: String, event: InputEvent) -> void:
	var events := InputMap.action_get_events(action)
	var replaced := false
	InputMap.action_erase_events(action)
	for held in events:
		if not replaced and held.get_class() == event.get_class():
			InputMap.action_add_event(action, event)
			replaced = true
		else:
			InputMap.action_add_event(action, held)
	if not replaced:
		InputMap.action_add_event(action, event)

static func reset() -> void:
	InputMap.load_from_project_settings()

# What differs from the project's map: {action: {"pad": button, "key": physical keycode}}
static func changes() -> Dictionary:
	var out := {}
	for action in ACTIONS:
		if pad_button(action) != default_pad_button(action) or key(action) != default_key(action):
			out[action] = {"pad": pad_button(action), "key": key(action)}
	return out

static func apply(saved: Dictionary) -> void:
	reset()
	for action in saved:
		if not ACTIONS.has(action) or not saved[action] is Dictionary:
			continue
		var pad := int(saved[action].get("pad", -1))
		var keycode := int(saved[action].get("key", 0))
		if pad >= 0 and pad != pad_button(action):
			_set_first(action, _pad_event(pad))
		if keycode != 0 and keycode != key(action):
			_set_first(action, _key_event(keycode))

static func _defaults(action: String) -> Array:
	var setting = ProjectSettings.get_setting("input/" + action, {})
	return setting.get("events", []) if setting is Dictionary else []

static func _first(events: Array, kind: String) -> InputEvent:
	for event in events:
		if event.get_class() == kind:
			return event
	return null

static func _pad_event(button: int) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button as JoyButton
	return event

static func _key_event(keycode: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = keycode as Key
	return event
