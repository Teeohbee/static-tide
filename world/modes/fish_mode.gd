class_name FishMode
extends WardMode
# Fishing from the bow, in the world (ADR 0004): A at a spot by day starts it, B leaves when nothing's biting or on
# the line. Each cast is ReelApp's; this mode hands it the pad, plays its
# sounds and rumble, puts the float out on the water and names the camera's shot for each beat
# (Ward.camera_shot asks shot()).

const BITE_PUSH := 0.1  # The camera pushes in this share of the way to the float on a bite
const PUSH_SPEED := 0.5  # ... over 0.2 s
const HOOK_KICK := 0.035  # Radians (2 degrees): the camera jolts up as the hook sets
const BITE_PITCH := {"light": 1.0, "heavy": 0.5, "rare": 1.335}  # An octave down, a fourth up
const BITE_SPLASH_PITCH := {"light": 1.2, "heavy": 0.55, "rare": 1.0}
const BITE_SPLASH_DB := {"light": -2.0, "heavy": 5.0, "rare": 1.0}
const BITE_RUMBLE := {"light": "bite", "heavy": "bite_heavy", "rare": "bite_rare"}

var reel: ReelApp  # The casts at this spot, or null when not fishing
var _reel_latched := false  # Reeling on, with the reel setting on toggle
var _act_held := false

# Whether A reels this frame, and whether toggle reeling stays on: [held, latched]
static func reel_input(toggle: bool, latched: bool, act_down: bool, act_pressed: bool) -> Array:
	if not toggle:
		return [act_down, false]
	if act_pressed:
		latched = not latched
	return [latched, latched]

func enter() -> void:
	_reel_latched = false
	reel = ReelApp.new(ward.nearest_spot(), ward.rng)
	reel.landed.connect(GameState.save)
	ward.barge.hide_line()
	ward.hud.readout_visible = false
	ward.fishing_hud.visible = true

func exit() -> void:
	ward.barge.hide_line()
	ward.barge.clear_catch()
	ward.catch_card.close()
	ward.hud.readout_visible = true
	ward.fishing_hud.visible = false
	ward.fishing_hud.session = null
	ward.camera_rig.push_in = 0.0
	Haptics.release("strain")
	reel = null

# The camera's shot for this beat of the cast
func shot() -> CameraRig.Shot:
	if reel == null or reel.screen == ReelApp.Screen.LANDED:
		return CameraRig.Shot.FISH_LAND
	if reel.screen != ReelApp.Screen.CASTING:
		return CameraRig.Shot.FISH_CAST
	match reel.session.state:
		FishingSession.State.CHARGING:
			return CameraRig.Shot.FISH_CAST
		FishingSession.State.REELING:
			return CameraRig.Shot.FISH_FIGHT
		FishingSession.State.CAUGHT:
			return CameraRig.Shot.FISH_LAND
	return CameraRig.Shot.FISH_FLOAT

func process(delta: float, input: WardInput) -> void:
	GameState.advance_time(delta)
	if (input.just_pressed("back") or input.just_pressed("pause")) and reel.can_leave():
		var to_pause := input.just_pressed("pause")
		Audio.play_cue("ui_move")
		ward.stop_fishing()
		if to_pause:
			ward.open_menu(PauseMenu.new(ward))
		return
	var step := int(input.just_pressed("move_right")) - int(input.just_pressed("move_left"))
	if step != 0 and reel.move_sideways(step):
		Audio.play_cue("ui_move")
	var reel_strength := Input.get_action_strength("reel")
	_act_held = _reeling_act(input)
	reel.tick(delta, _act_held, input.act_pressed, reel_strength, Input.get_axis("move_left", "move_right"))
	_play(input, reel_strength)
	_pose(delta, maxf(reel_strength, 1.0 if input.act_down else 0.0))
	ward.hud.set_prompts(prompts())
	_show_instruments()

# Held A, or with toggle reeling, A on until the next press; the press that hooks a fish starts it
func _reeling_act(input: WardInput) -> bool:
	var state := reel.session.state if reel.screen == ReelApp.Screen.CASTING else -1
	if state == FishingSession.State.REELING:
		var step: Array = reel_input(ward.settings.reel_toggle, _reel_latched, input.act_down, input.act_pressed)
		_reel_latched = step[1]
		return step[0]
	_reel_latched = ward.settings.reel_toggle and state == FishingSession.State.BITE and input.act_pressed
	return input.act_down

# Where the overlay's instruments go: where the cast would land while charging, by the float once it's out
func _show_instruments() -> void:
	var overlay := ward.fishing_hud
	overlay.session = reel.session if reel.screen == ReelApp.Screen.CASTING else null
	if overlay.session == null:
		return
	var camera := ward.camera
	var barge := ward.barge
	overlay.aim_at = camera.unproject_position(barge.cast_point(FishingSession.cast_distance_for(reel.session.power)))
	var float_at := barge.bobber.global_position
	float_at.y = maxf(float_at.y, 0.0)  # On the water, even with the float dragged under it
	overlay.float_on_screen = barge.line_out and not camera.is_position_behind(float_at)
	overlay.float_at = camera.unproject_position(float_at)
	overlay.run_dir = camera.unproject_position(float_at + barge.global_basis.x) - overlay.float_at
	overlay.bait = GameState.current_bait
	overlay.bait_left = -1 if GameState.current_bait == Bait.DEFAULT or Bait.is_lure(GameState.current_bait) \
		else int(GameState.bait.get(GameState.current_bait, 0))
	overlay.fish_name = "" if Upgrades.sonar(GameState.upgrades) < 1 else String(reel.session.fish.get("name", ""))

# What the buttons do now, for the prompt bar
func prompts() -> Array:
	if reel.screen == ReelApp.Screen.LANDED:
		return [["A", "Cast again"], ["B", "Stop fishing"]]
	if reel.screen != ReelApp.Screen.CASTING:
		return [["B", "Stop fishing"]]
	match reel.session.state:
		FishingSession.State.CHARGING:
			var charging := [["A", "Hold to cast"]]
			if GameState.owned_baits().size() > 1:
				charging.append(["← →", "Bait"])
			charging.append(["B", "Stop fishing"])
			return charging
		FishingSession.State.WAITING:
			return [["B", "Reel in"]]
		FishingSession.State.BITE:
			return [["A", "Hook it"]]
		FishingSession.State.REELING:
			if ward.settings.reel_toggle:
				return [["A", "Stop reeling" if _reel_latched else "Reel"], ["STICK", "Against its run"]]
			return [["RT", "Reel"], ["STICK", "Against its run"]]
	return []

# The cast's sounds and rumble, the float on the water, and what the catch was or why it got away
func _play(_input: WardInput, reel_strength: float) -> void:
	var events := reel.last_events
	var barge := ward.barge
	if "cast" in events:
		barge.clear_catch()
		ward.catch_card.close()
		Audio.play_cue("rod_swish")
		barge.cast_float(barge.cast_point(reel.session.cast_distance), reel.session.flight_seconds)
	if "plop" in events:
		Audio.play_cue("cast_plop")
		barge.ripple(barge.bobber_target, 1.0)
	if "nibble" in events:
		Audio.play_cue("nibble_tick")
		Haptics.play("nibble")
		barge.ripple(barge.bobber_target, 0.45)
	if "spooked" in events:
		barge.ripple(barge.bobber_target, 0.7)
	if "bite" in events:
		# Picture, sound and rumble on the same frame, and all three say what kind of fish it is
		var kind := FishDb.bite_kind(reel.session.fish)
		Audio.play_cue("bite", BITE_PITCH[kind])
		Audio.play_cue("bite_splash", BITE_SPLASH_PITCH[kind], BITE_SPLASH_DB[kind])
		Haptics.play(BITE_RUMBLE[kind])
		barge.swirl.open(kind, barge.bobber_target)
	elif reel.screen != ReelApp.Screen.CASTING or reel.session.state != FishingSession.State.BITE:
		barge.swirl.close()
	if "hook" in events:
		# The strike: a knock, a jolt in the hands, the camera kicked up and the rod snapped back
		Audio.play_cue("hook_thunk")
		Haptics.play("hook")
		ward.camera_rig.kick(HOOK_KICK)
		barge.set_hook()
	if "run" in events:
		Audio.play_cue("line_zing")
		Haptics.play("run_start")
		barge.ripple(barge.bobber.global_position, 0.8)
	if "jump" in events:
		barge.leap(reel.session.fish, float(reel.session.fish_dir), FishingSession.JUMP_SECONDS)
		Audio.play_cue("bite_splash")
	if "catch" in events:
		# Out of the water on the line and up onto the deck; its card comes up when it lands (or A skips the lift)
		if reel.last_catch.get("is_new", false):
			Audio.play_cue("catch_fish")
		Audio.play_cue("land_splash")
		ward.barge.hide_line()
		barge.lift_catch(reel.last_catch.fish, ReelApp.LIFT_SECONDS)
	if barge.take_catch_hit_deck():
		Audio.play_cue("fish_flop")
	if "card" in events:
		barge.finish_lift()
		ward.catch_card.show_catch(reel.last_catch)
		var landed := reel.last_catch
		if landed.is_record:
			Haptics.play("record")
		elif landed.is_new or FishDb.stars(landed.fish, landed.weight) >= 2:
			Haptics.play("catch_big")
		else:
			Haptics.play("catch_small")
	if "lose" in events:
		Audio.play_cue("lose")
		ward.barge.hide_line()
		ward.hud.toast(reel.message, 4.0)
	if reel.screen == ReelApp.Screen.CASTING and reel.session.state == FishingSession.State.REELING:
		Audio.reel_winch(maxf(reel_strength, 1.0 if _act_held else 0.0), reel.session.tension)
		Ambience.approach_landing(1.0 - reel.session.distance / maxf(reel.session.cast_distance, 1.0))
		# The strain follows the tension the whole fight, and pulses in the red
		var tension := reel.session.tension
		if tension >= FishingHud.RED_LINE:
			Haptics.hold("strain", 1.0 if fmod(ward.fishing_hud.time, 0.35) < 0.18 else 0.4)
		elif tension > 0.1:
			Haptics.hold("strain", tension * 0.6)

# The rod winds back while charging and bows in the fight, reeled at reeling (0-1); the camera leans in on a bite
# and eases back after
func _pose(delta: float, reeling: float) -> void:
	var charging := reel.screen == ReelApp.Screen.CASTING and reel.session.state == FishingSession.State.CHARGING
	if charging:
		ward.barge.wind(reel.session.power)
	elif reel.screen == ReelApp.Screen.CASTING and reel.session.state == FishingSession.State.REELING:
		ward.barge.strain(reel.session.tension, float(reel.session.fish_dir), delta, reeling)
	var biting := reel.screen == ReelApp.Screen.CASTING and reel.session.state == FishingSession.State.BITE
	var rig := ward.camera_rig
	rig.push_in = move_toward(rig.push_in, BITE_PUSH if biting else 0.0, delta * (PUSH_SPEED if biting else PUSH_SPEED * 0.4))
