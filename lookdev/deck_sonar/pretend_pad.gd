class_name PretendPad
extends RefCounted
# A simulated player's thumbs, sent as real pad events so the whole path from button to winch is played

var _skill: SteerPlayer.Skill
var _rng: RandomNumberGenerator
var _haul: SteerHaul
var _player: SteerPlayer
var _held := false

func _init(skill: SteerPlayer.Skill, rng: RandomNumberGenerator) -> void:
	_skill = skill
	_rng = rng

func press(haul: SteerHaul, delta: float) -> void:
	if haul != _haul:
		_haul = haul
		_player = SteerPlayer.new(haul, _skill, _rng)
	_player.think(delta)
	button(JOY_BUTTON_A, _player.hold)
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	# The dead zone takes the first 0.3 of the stick's travel
	stick.axis_value = signf(_player.move) * lerpf(0.3, 1.0, absf(_player.move)) if _player.move != 0.0 else 0.0
	Input.parse_input_event(stick)

func button(which: JoyButton, down: bool) -> void:
	if down == _held:
		return
	_held = down
	var event := InputEventJoypadButton.new()
	event.button_index = which
	event.pressed = down
	event.pressure = 1.0 if down else 0.0
	Input.parse_input_event(event)
