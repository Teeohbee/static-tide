class_name InputRemap
extends RefCounted
# Rebinding the controls: each action's first pad button and first key can be changed, a binding another action
# holds swaps slot for slot, and reset goes back to project.godot's map. Sticks and triggers stay as they are.
# GameSettings keeps the changes; the ward applies them at start.

const ACTIONS := {
	"act": "Act / choose",
	"back": "Back",
	"reel": "Reel / jog",
	"throttle": "Throttle",
	"astern": "Astern",
	"rest": "Rest",
	"fish_log": "Ship log",
	"next_target": "Next target",
	"pause": "Pause",
	"move_up": "Move up",
	"move_down": "Move down",
	"move_left": "Move left",
	"move_right": "Move right",
	"look_left": "Look left",
	"look_right": "Look right",
	"look_up": "Look up",
	"look_down": "Look down",
	"first_person": "First person",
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

# Each returns false, changing nothing, when the binding belongs to another action and this one has none of that
# kind to give it in exchange
static func bind_pad(action: String, button: int) -> bool:
	return _bind(action, _pad_event(button))

static func bind_key(action: String, keycode: int) -> bool:
	return _bind(action, _key_event(keycode))

# Puts event in action's first slot of its kind. Whoever held it gets action's old one in that same slot.
static func _bind(action: String, event: InputEvent) -> bool:
	var events := InputMap.action_get_events(action)
	var first := _index_of_kind(events, event.get_class())
	var own := _index_matching(events, event)
	if own >= 0:
		if own != first:
			events[own] = events[first]
			events[first] = event
			_set_events(action, events)
		return true
	for other: String in ACTIONS:
		if other == action:
			continue
		var theirs := InputMap.action_get_events(other)
		var at := _index_matching(theirs, event)
		if at < 0:
			continue
		if first < 0:
			return false
		theirs[at] = events[first]
		_set_events(other, theirs)
	if first < 0:
		events.append(event)
	else:
		events[first] = event
	_set_events(action, events)
	return true

static func _index_of_kind(events: Array, kind: String) -> int:
	for i in events.size():
		if events[i].get_class() == kind:
			return i
	return -1

static func _index_matching(events: Array, event: InputEvent) -> int:
	for i in events.size():
		if events[i].get_class() == event.get_class() and events[i].is_match(event, true):
			return i
	return -1

static func _set_events(action: String, events: Array) -> void:
	InputMap.action_erase_events(action)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)

static func reset() -> void:
	InputMap.load_from_project_settings()

# The actions whose bindings differ from the project's, each with its whole list: [{"pad": b} | {"key": k}
# | {"axis": a, "value": v}]
static func changes() -> Dictionary:
	var out := {}
	for action: String in ACTIONS:
		var now := _encode(InputMap.action_get_events(action))
		if now != _encode(_defaults(action)):
			out[action] = now
	return out

static func apply(saved: Dictionary) -> void:
	reset()
	for action: Variant in saved:
		if ACTIONS.has(action) and saved[action] is Array:
			_set_events(action, _decode(saved[action]))
	_settle_clashes(saved)

# A binding saved before an action existed may be on the button that action starts with. The saved one keeps it, and
# the other takes a button or key the saved one gave up. Two that start out sharing one (walking and the throttle) go on
# sharing it.
static func _settle_clashes(saved: Dictionary) -> void:
	for action: String in ACTIONS:
		if saved.has(action):
			continue
		var events := InputMap.action_get_events(action)
		for i in events.size():
			var taker := _held_by(saved.keys(), events[i])
			if taker == "" or _index_matching(_defaults(taker), events[i]) >= 0:
				continue
			var spare := _defaults(taker).filter(func(event: InputEvent) -> bool:
				return event.get_class() == events[i].get_class() and _held_by(ACTIONS.keys(), event) == "")
			events[i] = spare[0] if not spare.is_empty() else null
		_set_events(action, events.filter(func(event: InputEvent) -> bool: return event != null))

static func _held_by(actions: Array, event: InputEvent) -> String:
	for action: Variant in actions:
		if ACTIONS.has(action) and _index_matching(InputMap.action_get_events(action), event) >= 0:
			return action
	return ""

static func _encode(events: Array) -> Array:
	var out := []
	for event: InputEvent in events:
		if event is InputEventJoypadButton:
			out.append({"pad": event.button_index})
		elif event is InputEventKey:
			out.append({"key": event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode})
		elif event is InputEventJoypadMotion:
			out.append({"axis": event.axis, "value": event.axis_value})
	return out

static func _decode(entries: Array) -> Array:
	var out := []
	for entry: Variant in entries:
		if not entry is Dictionary:
			continue
		if entry.has("pad"):
			out.append(_pad_event(int(entry.pad)))
		elif entry.has("key"):
			out.append(_key_event(int(entry.key)))
		elif entry.has("axis"):
			var motion := InputEventJoypadMotion.new()
			motion.axis = int(entry.axis) as JoyAxis
			motion.axis_value = float(entry.value)
			out.append(motion)
	return out

static func _defaults(action: String) -> Array:
	var setting: Variant = ProjectSettings.get_setting("input/" + action, {})
	return setting.get("events", []) if setting is Dictionary else []

static func _first(events: Array, kind: String) -> InputEvent:
	for event: InputEvent in events:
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
