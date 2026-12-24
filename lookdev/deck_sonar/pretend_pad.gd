class_name PretendPad
extends RefCounted
# A simulated player's thumbs, sent as real pad events so the whole path from button to winch is played

const READS_FOR := 2.5  # Seconds over what came up

var _waited := 0.0
var _skill: SteerPlayer.Skill
var _rng: RandomNumberGenerator
var _haul: SteerHaul
var _player: SteerPlayer
var _held := false

func _init(skill: SteerPlayer.Skill, rng: RandomNumberGenerator) -> void:
	_skill = skill
	_rng = rng

func press(run: SonarRun, delta: float) -> void:
	_waited += delta
	if run.stage != SonarRun.Stage.HAUL:
		_stick(0.0)
		button(JOY_BUTTON_A, _waited > READS_FOR)
		if _waited > READS_FOR:
			_waited = -0.2
		return
	if run.haul != _haul:
		_haul = run.haul
		_player = SteerPlayer.new(_haul, _skill, _rng)
	if not _haul.landed:
		_waited = 0.0
	_player.think(delta)
	button(JOY_BUTTON_A, _player.hold)
	_stick(_player.move)

# The dead zone takes the first 0.3 of the stick's travel
func _stick(over: float) -> void:
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = signf(over) * lerpf(0.3, 1.0, absf(over)) if over != 0.0 else 0.0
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
