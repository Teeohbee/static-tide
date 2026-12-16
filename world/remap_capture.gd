class_name RemapCapture
extends Node
# Waits for the next button or key press and gives it to an action (InputRemap). The press is eaten, and the
# menu ignores input until the frame after, so the press that binds can't also pick a row.

signal finished

const TIMEOUT := 5.0

var action := ""
var refused := false  # The last press belonged to an action this one had nothing to swap with
var _left := 0.0
var _ended_frame := -1

func begin(for_action: String) -> void:
	action = for_action
	refused = false
	_left = TIMEOUT

func busy() -> bool:
	return action != "" or Engine.get_process_frames() <= _ended_frame + 1

func seconds_left() -> int:
	return ceili(_left)

func _process(delta: float) -> void:
	if action == "":
		return
	_left -= delta
	if _left <= 0.0:
		_end()

func _input(event: InputEvent) -> void:
	if action == "" or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventJoypadButton:
		refused = not InputRemap.bind_pad(action, (event as InputEventJoypadButton).button_index)
	elif event is InputEventKey:
		var keycode := (event as InputEventKey).physical_keycode
		refused = not InputRemap.bind_key(action, keycode if keycode != KEY_NONE else (event as InputEventKey).keycode)
	else:
		return
	get_viewport().set_input_as_handled()
	_end()

func _end() -> void:
	action = ""
	_ended_frame = Engine.get_process_frames()
	finished.emit()
