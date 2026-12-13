class_name TerminalMode
extends WardMode
# At the terminal (docs/spec.md: "the terminal is a place"). Coming in, the camera pushes from where it was into
# the screen on the cabin wall until the screen fills the frame, then the fullscreen terminal cuts in and the
# controls are the terminal's: up and down move its focus, act opens. Back (or pause) hides the fullscreen view and
# the camera pulls back out to the sailing shot before the barge has the controls again. Time passes, as it does
# fishing. The camera push is ported from Deadcast's SkylineShot.push_to_terminal; its glow fade isn't needed,
# because toggling glow only stalls the Compatibility renderer and this is Forward+.

enum Step { PUSHING_IN, AT_THE_SCREEN, PULLING_OUT }

const PUSH_SECONDS := 0.9
const SCREEN_DISTANCE := 0.3  # Close enough that the 0.31 m-tall screen fills the 55-degree frame

var step := Step.PUSHING_IN
var push_progress := 0.0  # 0 where the camera started, 1 at the screen
var camera_started_at := Transform3D.IDENTITY

func enter() -> void:
	ward.terminal.wake()
	ward.camera_rig.hold = true  # The push places the camera itself
	camera_started_at = ward.camera.global_transform
	push_progress = 0.0
	step = Step.PUSHING_IN

func exit() -> void:
	ward.terminal.sleep()
	ward.terminal_view.visible = false
	ward.camera_rig.hold = false

func process(delta: float, input: WardInput) -> void:
	GameState.advance_time(delta)
	match step:
		Step.PUSHING_IN:
			push_progress = minf(push_progress + delta / PUSH_SECONDS, 1.0)
			_place_camera()
			if push_progress >= 1.0:
				step = Step.AT_THE_SCREEN
				ward.terminal_view.visible = true
		Step.AT_THE_SCREEN:
			_use_the_terminal(input)
		Step.PULLING_OUT:
			push_progress = maxf(push_progress - delta / PUSH_SECONDS, 0.0)
			_place_camera()
			if push_progress <= 0.0:
				ward._resume_free()

func _use_the_terminal(input: WardInput) -> void:
	if input.just_pressed("move_up"):
		ward.terminal.move(-1)
		Audio.play_cue("ui_move")
	elif input.just_pressed("move_down"):
		ward.terminal.move(1)
		Audio.play_cue("ui_move")
	elif input.act_pressed:
		ward.terminal.pick()
		Audio.play_cue("ui_select")
	elif input.just_pressed("back") or input.just_pressed("pause"):
		Audio.play_cue("ui_move")
		ward.terminal_view.visible = false
		# Back out to where the barge's camera wants to be now, not where it was
		camera_started_at = ward.camera_rig.target(CameraRig.Shot.SAIL)
		step = Step.PULLING_OUT

# Eased in and out, like Deadcast's push
func _place_camera() -> void:
	var eased := smoothstep(0.0, 1.0, push_progress)
	ward.camera.global_transform = camera_started_at.interpolate_with(screen_pose(ward.barge.terminal_screen), eased)

# Square on to the screen, just in front of it
static func screen_pose(screen: Node3D) -> Transform3D:
	var facing := screen.global_basis.z.normalized()  # A quad faces +z
	var eye := screen.global_position + facing * SCREEN_DISTANCE
	return Transform3D(Basis.looking_at(-facing), eye)
