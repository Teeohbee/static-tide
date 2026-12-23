extends Node
# The InputGlyphs autoload: which device the player is on, and how a prompt's button label ("A", "RT", "D-PAD")
# should look on it. On a pad, a Steam Deck button icon (Kenney, CC0, white on clear so callers tint it). On a
# keyboard, the keycap bound to the same action in the project's input map. The cursor hides on a pad and comes
# back when the mouse moves or a key is pressed. Ported from Deadcast's InputGlyphs.

signal device_changed(new_mode: int)

enum Mode { KEY, PAD }

# The action behind each prompt button label, as the Controls table in the README has it. Direction labels
# name two actions, shown as a pair of keys.
const ACTIONS_FOR_BUTTON_LABEL := {
	"A": ["act"],
	"B": ["back"],
	"X": ["rest"],
	"Y": ["fish_log"],
	"RT": ["reel"],
	"THROTTLE": ["throttle"],
	"ASTERN": ["astern"],
	"LB": ["next_target"],
	"MENU": ["pause"],
	"STICK": ["move_left", "move_right"],
	"← →": ["move_left", "move_right"],
	"D-PAD": ["move_up", "move_down"],
	"R-STICK": ["look_left", "look_right"],
	"LOOK": ["look_up", "look_down"],
	"R3": ["first_person"],
}

# The Steam Deck icon for every label above (a test holds it to that). A label passed in that isn't here, which
# no caller should do, falls back to a drawn ring with the label in it.
const PAD_ICON_PATH_FOR_BUTTON_LABEL := {
	"A": "res://assets/kenney/input-glyphs/steamdeck_button_a.svg",
	"B": "res://assets/kenney/input-glyphs/steamdeck_button_b.svg",
	"X": "res://assets/kenney/input-glyphs/steamdeck_button_x.svg",
	"Y": "res://assets/kenney/input-glyphs/steamdeck_button_y.svg",
	"RT": "res://assets/kenney/input-glyphs/steamdeck_button_r2.svg",
	"THROTTLE": "res://assets/kenney/input-glyphs/steamdeck_button_r2.svg",
	"ASTERN": "res://assets/kenney/input-glyphs/steamdeck_button_l2.svg",
	"LB": "res://assets/kenney/input-glyphs/steamdeck_button_l1.svg",
	"MENU": "res://assets/kenney/input-glyphs/steamdeck_button_options.svg",
	"STICK": "res://assets/kenney/input-glyphs/steamdeck_stick_l.svg",
	"← →": "res://assets/kenney/input-glyphs/steamdeck_dpad_horizontal.svg",
	"D-PAD": "res://assets/kenney/input-glyphs/steamdeck_dpad_vertical.svg",
	"R3": "res://assets/kenney/input-glyphs/steamdeck_stick_r.svg",
	"LOOK": "res://assets/kenney/input-glyphs/steamdeck_stick_r.svg",
	"R-STICK": "res://assets/kenney/input-glyphs/steamdeck_stick_r.svg",
}

# Key names too long for a keycap
const SHORT_KEY_NAMES := {
	"BACKSPACE": "BKSP",
	"ESCAPE": "ESC",
}

# A stick push past this counts as using the pad; less is drift.
const STICK_WAKE_AXIS_VALUE := 0.5
# A deliberate mouse move, not a bumped desk, brings the cursor back.
const MOUSE_WAKE_PIXELS := 8.0

var mode: int = Mode.KEY
var _pad_icons := {}  # button label -> Texture2D, see pad_icon

func _ready() -> void:
	# A pad already connected at launch (the Steam Machine) shows pad prompts from the first screen.
	if not Input.get_connected_joypads().is_empty():
		set_mode(Mode.PAD)

func _input(event: InputEvent) -> void:
	update_mode_from_event(event)

func update_mode_from_event(event: InputEvent) -> void:
	var new_mode := mode
	if event is InputEventJoypadButton:
		new_mode = Mode.PAD
	elif event is InputEventJoypadMotion:
		var stick_event := event as InputEventJoypadMotion
		if absf(stick_event.axis_value) >= STICK_WAKE_AXIS_VALUE:
			new_mode = Mode.PAD
	elif event is InputEventKey or event is InputEventMouseButton:
		new_mode = Mode.KEY
	elif event is InputEventMouseMotion:
		var mouse_motion_event := event as InputEventMouseMotion
		if mouse_motion_event.relative.length() >= MOUSE_WAKE_PIXELS:
			new_mode = Mode.KEY
	set_mode(new_mode)

func set_mode(new_mode: int) -> void:
	if new_mode == mode:
		return
	mode = new_mode
	Input.mouse_mode = mouse_mode_for(mode)
	device_changed.emit(mode)

# The cursor is noise on a pad, so it hides until the mouse or keyboard is used again.
static func mouse_mode_for(device_mode: int) -> Input.MouseMode:
	if device_mode == Mode.PAD:
		return Input.MOUSE_MODE_HIDDEN
	return Input.MOUSE_MODE_VISIBLE

# The Steam Deck icon for a button label, or null on a keyboard or for a label without one. Kept here once
# loaded: callers only hold an icon while they draw, and Godot's resource cache doesn't keep it alive, so a
# texture nobody holds is freed after the draw and the canvas shows a blank square where it was.
# The face button a prompt's action is on now, so a remapped action shows the button it moved to
static func pad_label(button_label: String) -> String:
	var actions: Array = ACTIONS_FOR_BUTTON_LABEL.get(button_label, [])
	if actions.size() != 1 or InputRemap.pad_button(actions[0]) == InputRemap.default_pad_button(actions[0]):
		return button_label
	return InputRemap.pad_name(InputRemap.pad_button(actions[0]))

func pad_icon(button_label: String) -> Texture2D:
	button_label = pad_label(button_label)
	if mode != Mode.PAD or not PAD_ICON_PATH_FOR_BUTTON_LABEL.has(button_label):
		return null
	if not _pad_icons.has(button_label):
		_pad_icons[button_label] = load(PAD_ICON_PATH_FOR_BUTTON_LABEL[button_label]) as Texture2D
	return _pad_icons[button_label]

func button_labels_with_pad_icons() -> Array:
	return PAD_ICON_PATH_FOR_BUTTON_LABEL.keys()

# The keyboard key for a button label, such as "SPACE" for "A" or "A/D" for "STICK"; empty for an unknown label.
func keycap(button_label: String) -> String:
	if not ACTIONS_FOR_BUTTON_LABEL.has(button_label):
		return ""
	var key_names: Array[String] = []
	for action_name: String in ACTIONS_FOR_BUTTON_LABEL[button_label]:
		key_names.append(shortest_key_name_for_action(action_name))
	return "/".join(key_names)

# Of the keys bound to an action, the one with the shortest name; ties go to the key bound first.
static func shortest_key_name_for_action(action_name: String) -> String:
	var shortest_key_name := ""
	if not InputMap.has_action(action_name):
		return shortest_key_name
	for bound_event in InputMap.action_get_events(action_name):
		if not bound_event is InputEventKey:
			continue
		var key_name := key_name_for_event(bound_event as InputEventKey)
		if shortest_key_name.is_empty() or key_name.length() < shortest_key_name.length():
			shortest_key_name = key_name
	return shortest_key_name

static func key_name_for_event(key_event: InputEventKey) -> String:
	var keycode := key_event.keycode
	if key_event.physical_keycode != KEY_NONE:
		# A physical binding names a position on the keyboard: say what that key is on this layout (Q on AZERTY)
		keycode = DisplayServer.keyboard_get_keycode_from_physical(key_event.physical_keycode)
	var key_name := OS.get_keycode_string(keycode).to_upper()
	return SHORT_KEY_NAMES.get(key_name, key_name)
