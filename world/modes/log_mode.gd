class_name LogMode
extends WardMode
# The ship log: left and right turn the page, up and down browse it (held, they run on); back, the log's own button
# or pause closes it

const REPEAT_AFTER := 0.35
const REPEAT_EVERY := 0.08

var _held := 0.0

func enter() -> void:
	_held = 0.0

func process(delta: float, input: WardInput) -> void:
	if read(delta, input):
		ward._resume_free()

# True once it's closed, so whoever opened the log takes the controls back
func read(delta: float, input: WardInput) -> bool:
	if input.just_pressed("move_left"):
		ward.ship_log.turn(-1)
	elif input.just_pressed("move_right"):
		ward.ship_log.turn(1)
	else:
		_browse(delta, input)
	if input.just_pressed("back") or input.just_pressed("fish_log") or input.just_pressed("pause"):
		ward.ship_log.visible = false
		Audio.play_cue("ui_move")
		return true
	return false

func _browse(delta: float, input: WardInput) -> void:
	if input.just_pressed("move_up") or input.just_pressed("move_down"):
		_held = 0.0
		ward.ship_log.move(-1 if input.just_pressed("move_up") else 1)
		return
	var direction := int(Input.is_action_pressed("move_down")) - int(Input.is_action_pressed("move_up"))
	if direction == 0:
		_held = 0.0
		return
	_held += delta
	if _held >= REPEAT_AFTER:
		_held -= REPEAT_EVERY
		ward.ship_log.move(direction)
