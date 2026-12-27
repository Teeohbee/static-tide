class_name RemapMenu
extends ZoneMenu
# Buttons and keys, from Settings' CONTROLS tab: every action with its pad button and key. Act on a row waits for
# the next press; a binding another action holds swaps with it. Saved at once.

const OLD_GAME_ACTIONS := ["fish_log", "rest"]

func open(keep_row := 0) -> void:
	var rows := []
	var capturing := zone.remap_capture.action
	for action: String in InputRemap.ACTIONS:
		if action in OLD_GAME_ACTIONS and not zone.has_old_game():
			continue
		var value := "%s  /  %s" % [InputRemap.pad_name(InputRemap.pad_button(action)), _key_name(InputRemap.key(action))]
		if action == capturing:
			value = "PRESS...  %d" % zone.remap_capture.seconds_left()
		rows.append({"id": action, "text": "Jog" if action == "reel" and not zone.has_old_game() else InputRemap.ACTIONS[action], "value": value,
			"desc": "Press a button or a key for this. Sticks and triggers stay as they are."})
	rows.append({"id": "reset", "text": "Reset to defaults", "enabled": not InputRemap.changes().is_empty(),
		"why": "Every button is where it started."})
	rows.append({"id": "back", "text": "Back"})
	show_rows("Controls", rows, UiKit.TEAL, "PAD  /  KEY", keep_row)

func choose(id: String) -> void:
	match id:
		"back":
			back()
			return
		"reset":
			InputRemap.reset()
			_save()
		_:
			zone.remap_capture.begin(id)
	open(zone.menu.selected)

var _shown_seconds := -1

# Counts down on the row that's waiting for a press
func tick() -> void:
	var seconds := zone.remap_capture.seconds_left() if zone.remap_capture.action != "" else -1
	if seconds != _shown_seconds:
		_shown_seconds = seconds
		open(zone.menu.selected)

func on_captured() -> void:
	if zone.remap_capture.refused:
		Audio.play_cue("ui_deny")
		zone.hud.toast("That one's taken, and this has no button to swap for it. Pick a free one.")
	_save()
	open(zone.menu.selected)

func back() -> void:
	var settings_menu := SettingsMenu.new(zone)
	settings_menu.group = SettingsMenu.Group.CONTROLS
	zone.open_menu(settings_menu, row_of("remap", settings_menu.shown_rows()))

func _save() -> void:
	zone.settings.bindings = InputRemap.changes()
	zone.settings.save()

static func _key_name(keycode: int) -> String:
	if keycode == 0:
		return "-"
	var event := InputEventKey.new()
	event.physical_keycode = keycode as Key
	return InputGlyphs.key_name_for_event(event)
