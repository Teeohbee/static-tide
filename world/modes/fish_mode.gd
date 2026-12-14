class_name FishMode
extends WardMode
# Fishing from the bow, in the world (ADR 0004): A at a spot by day starts it, B leaves when nothing's biting or on
# the line. Each cast is ReelApp's, the same rules the terminal's REEL plays; this mode hands it the pad, plays its
# sounds and rumble, puts the float out on the water and names the camera's shot for each beat
# (Ward.camera_shot asks shot()).

const FLOP_AFTER_SPLASH_SECONDS := 0.35  # A landed fish: out of the water, then onto the deck

var reel: ReelApp  # The casts at this spot, or null when not fishing

func enter() -> void:
	reel = ReelApp.new(ward.nearest_spot(), ward.rng)
	reel.landed.connect(GameState.save)
	ward.barge.hide_line()

func exit() -> void:
	ward.barge.hide_line()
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
	reel.tick(delta, input.act_down, input.act_pressed, reel_strength, Input.get_axis("move_left", "move_right"))
	_play(input, reel_strength)
	ward.hud.set_prompts(prompts())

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
			return [["RT", "Reel"], ["STICK", "Against its run"]]
	return []

# The cast's sounds and rumble, the float on the water, and what the catch was or why it got away
func _play(input: WardInput, reel_strength: float) -> void:
	var events := reel.last_events
	if "cast" in events:
		Audio.play_cue("blip")
		Audio.play_cue("cast_plop")
		ward.barge.show_line(ward.barge.cast_point(reel.session.cast_distance))
	if "bite" in events:
		Audio.play_cue("bite")
		Audio.play_cue("bite_splash")
		Input.start_joy_vibration(0, 0.3, 0.6, 0.25)
	if "catch" in events:
		Audio.play_cue("catch_fish")
		Audio.play_cue("land_splash")
		ward.get_tree().create_timer(FLOP_AFTER_SPLASH_SECONDS).timeout.connect(Audio.play_cue.bind("fish_flop"))
		ward.barge.hide_line()
		ward.hud.toast(catch_line(reel.last_catch), 4.0)
	if "lose" in events:
		Audio.play_cue("lose")
		ward.barge.hide_line()
		ward.hud.toast(reel.message, 4.0)
	if reel.screen == ReelApp.Screen.CASTING and reel.session.state == FishingSession.State.REELING:
		Audio.reel_winch(maxf(reel_strength, 1.0 if input.act_down else 0.0), reel.session.tension)
		if reel.session.is_surging():
			Input.start_joy_vibration(0, 0.0, 0.15 + reel.session.tension * 0.3, 0.05)

# The catch in one line, until the catch card has its own moment
static func catch_line(landed: Dictionary) -> String:
	var fish: Dictionary = landed.fish
	var result: Dictionary = landed.result
	var line := "%s  //  %.2f KG  %s" % [fish.name, landed.weight, FishDb.star_text(int(result.get("stars", 0)))]
	if result.get("is_new", false):
		line += "  //  NEW ENTRY"
	elif result.get("record", false):
		line += "  //  NEW RECORD"
	if landed.get("released", false):
		line += ". The cooler's full, so it goes back."
	return line
