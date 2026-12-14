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
const FLOP_AFTER_SPLASH_SECONDS := 0.35  # A landed fish: out of the water, then onto the deck
const SCREEN_DISTANCE := 0.3  # Close enough that the 0.31 m-tall screen fills the 55-degree frame

var step := Step.PUSHING_IN
var push_progress := 0.0  # 0 where the camera started, 1 at the screen
var camera_started_at := Transform3D.IDENTITY

func enter() -> void:
	ward.terminal.spot_here = ward.nearest_spot()
	ward.terminal.wake()
	if ward.terminal_app_to_open != "":
		ward.terminal.open_app(ward.terminal_app_to_open)
		ward.terminal_app_to_open = ""
	ward.camera_rig.hold = true  # The push places the camera itself
	camera_started_at = ward.camera.global_transform
	push_progress = 0.0
	step = Step.PUSHING_IN

func exit() -> void:
	ward.barge.hide_line()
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
			_use_the_terminal(delta, input)
		Step.PULLING_OUT:
			push_progress = maxf(push_progress - delta / PUSH_SECONDS, 0.0)
			_place_camera()
			if push_progress <= 0.0:
				ward.tell_or_resume()

func _use_the_terminal(delta: float, input: WardInput) -> void:
	if ward.terminal.app_open():
		_use_the_app(delta, input)
		return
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

# In an app: act drives it; back returns to the home screen when the app can be left (not mid-haul)
func _use_the_app(delta: float, input: WardInput) -> void:
	if input.just_pressed("move_up"):
		ward.terminal.move(-1)
	elif input.just_pressed("move_down"):
		ward.terminal.move(1)
	elif input.just_pressed("move_left"):
		if ward.terminal.move_sideways(-1):
			Audio.play_cue("ui_move")
	elif input.just_pressed("move_right"):
		if ward.terminal.move_sideways(1):
			Audio.play_cue("ui_move")
	ward.terminal.tick_app(delta, input.act_down, input.act_pressed, Input.get_action_strength("reel"),
		Input.get_axis("move_left", "move_right"))
	if ward.terminal.reel_app != null:
		_play_the_reel(ward.terminal.reel_app, input)
	elif ward.terminal.trace_app != null:
		_play_the_haul(ward.terminal.trace_app)
	elif input.act_pressed:
		Audio.play_cue("ui_move")
	if input.just_pressed("back") or input.just_pressed("pause"):
		if ward.terminal.close_app():
			ward.barge.hide_line()  # A cast left waiting comes in with the app
			Audio.play_cue("ui_move")

# The reel's sounds and rumble, and the line drawn from the barge while a cast is out
func _play_the_reel(reel_app: ReelApp, input: WardInput) -> void:
	var events := reel_app.last_events
	if "cast" in events:
		Audio.play_cue("blip")
		Audio.play_cue("cast_plop")
		ward.barge.show_line(ward.barge.cast_point(reel_app.session.cast_distance))
	if "bite" in events:
		Audio.play_cue("bite")
		Audio.play_cue("bite_splash")
		Input.start_joy_vibration(0, 0.3, 0.6, 0.25)
	if "catch" in events:
		Audio.play_cue("catch_fish")
		Audio.play_cue("land_splash")
		ward.get_tree().create_timer(FLOP_AFTER_SPLASH_SECONDS).timeout.connect(Audio.play_cue.bind("fish_flop"))
		ward.barge.hide_line()
	if "lose" in events:
		Audio.play_cue("lose")
		ward.barge.hide_line()
	if reel_app.screen == ReelApp.Screen.CASTING and reel_app.session.state == FishingSession.State.REELING:
		var reel_effort := maxf(Input.get_action_strength("reel"), 1.0 if input.act_down else 0.0)
		Audio.reel_winch(reel_effort, reel_app.session.tension)
		if reel_app.session.is_surging():
			Input.start_joy_vibration(0, 0.0, 0.15 + reel_app.session.tension * 0.3, 0.05)

# The haul's sounds, and a jolt through the pad when the line takes a hit or parts
func _play_the_haul(trace_app: TraceApp) -> void:
	var cue := TraceApp.cue_for(trace_app.last_events, trace_app.last_landing.get("outcome", ""))
	if cue.is_empty():
		return
	Audio.play_cue(cue)
	match cue:
		"line_hit":
			Input.start_joy_vibration(0, 0.5, 0.3, 0.12)
		"line_snap":
			Input.start_joy_vibration(0, 0.9, 0.7, 0.35)

# Eased in and out, like Deadcast's push
func _place_camera() -> void:
	var eased := smoothstep(0.0, 1.0, push_progress)
	ward.camera.global_transform = camera_started_at.interpolate_with(screen_pose(ward.barge.terminal_screen), eased)

# Square on to the screen, just in front of it
static func screen_pose(screen: Node3D) -> Transform3D:
	var facing := screen.global_basis.z.normalized()  # A quad faces +z
	var eye := screen.global_position + facing * SCREEN_DISTANCE
	return Transform3D(Basis.looking_at(-facing), eye)
