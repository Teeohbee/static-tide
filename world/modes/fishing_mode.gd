class_name FishingMode
extends WardMode
# Fishing from the barge: charging the cast (back puts the rod away, left and right change bait), the wait, the
# bite and the reel. Each cast is a FishingSession; a catch goes to the card, and the card comes back here.

var session: FishingSession  # This cast, or null when not fishing
var spot := ""  # The fishing spot the barge is at, or "" when not fishing
var cast_bait := Bait.DEFAULT  # The bait on the hook for this cast (the last of a pack is used up as it goes in)
var waiting_shard := false  # Whether a data shard was waiting at this spot when the cast was chosen

func start(fishing_spot: String) -> void:
	spot = fishing_spot
	ward._set_mode(Ward.Mode.FISHING)
	new_cast()

# Back to the rod after the catch card
func resume() -> void:
	ward._set_mode(Ward.Mode.FISHING)
	new_cast()

func stop() -> void:
	ward.barge.hide_line()
	session = null
	ward.overlay.session = null
	spot = ""
	ward._set_mode(Ward.Mode.ROAM)

func new_cast() -> void:
	session = FishingSession.new({}, GameState.reel_tier, ward.rng)
	session.bite_window = Upgrades.bite_window(GameState.upgrades) + (Angler.bite_window(GameState.xp) - FishingSession.BITE_WINDOW)
	session.tension_scale = Angler.tension_scale(GameState.xp)
	session.wait_scale = Upgrades.wait_scale(GameState.upgrades) * Calendar.BITE_WAIT[GameState.weather()]
	ward.overlay.session = session
	ward.overlay.sonar = Upgrades.sonar(GameState.upgrades)
	ward.barge.hide_line()
	choose_fish()

# What bites depends on the bait on the hook, so it's picked again if the bait changes while charging
func choose_fish() -> void:
	var conditions := GameState.conditions()
	cast_bait = GameState.current_bait
	session.fish = FishDb.pick(spot, GameState.hour, GameState.caught, GameState.flags,
		GameState.casts_without_shard.get(spot, 0), ward.rng, conditions, cast_bait)
	waiting_shard = FishDb.spot_has_waiting_shard(spot, GameState.hour, GameState.caught, GameState.flags, conditions)

func process(delta: float, input: WardInput) -> void:
	GameState.advance_time(delta)
	if session.state == FishingSession.State.CHARGING:
		if input.just_pressed("back"):
			Audio.play_cue("ui_move")
			stop()
			return
		var step := int(input.just_pressed("move_right")) - int(input.just_pressed("move_left"))
		if step != 0 and GameState.owned_baits().size() > 1:
			GameState.cycle_bait(step)
			Audio.play_cue("ui_move")
	var before := session.state
	var reel := Input.get_action_strength("reel")
	var steer := Input.get_axis("move_left", "move_right")
	session.update(delta, input.act_down, input.act_pressed, reel, steer)
	if before == FishingSession.State.CHARGING and session.state == FishingSession.State.WAITING:
		if GameState.current_bait != cast_bait:
			choose_fish()
		GameState.use_bait()
		ward.barge.show_line(ward.barge.cast_point(session.cast_distance))
		Audio.play_cue("blip")
	if before == FishingSession.State.WAITING and session.state == FishingSession.State.BITE:
		Audio.play_cue("bite")
		ward.fx.glitch(0.25)
		Input.start_joy_vibration(0, 0.3, 0.6, 0.25)
	if session.state == FishingSession.State.REELING:
		# Holding act reels at full, as the session reads it
		var reel_effort := maxf(reel, 1.0 if input.act_down else 0.0)
		Audio.reel_winch(reel_effort, session.tension)
	if session.state == FishingSession.State.REELING and session.is_surging():
		Input.start_joy_vibration(0, 0.0, 0.15 + session.tension * 0.3, 0.05)
	if session.is_over():
		finish_cast()

func finish_cast() -> void:
	var got_shard: bool = session.state == FishingSession.State.CAUGHT and session.fish.kind == "data"
	GameState.note_cast(spot, waiting_shard, got_shard)
	ward.barge.hide_line()
	if session.state == FishingSession.State.CAUGHT:
		land(session.fish, cast_bait)
	else:
		Audio.play_cue("lose")
		var heavy: bool = session.fish.get("heavy", false) and GameState.reel_tier < 2
		ward.hud.toast(FishingSession.lost_message(session.lost_reason, heavy), 4.0)
		new_cast()

# Lands a catch: records it, saves, and shows its card
func land(fish: Dictionary, bait := Bait.DEFAULT) -> void:
	var weight := FishDb.roll_weight(fish, ward.rng, Bait.size_bias(bait))
	var result := GameState.land_catch(fish.id, weight)
	GameState.save()
	if fish.kind == "data":
		Audio.play_cue("data_catch")
		ward.fx.glitch(0.8)
	else:
		Audio.play_cue("catch_fish")
	ward.card.show_catch(fish, weight, result.is_new, result)
	if result.rank_up:
		ward.hud.toast("Angler rank up: %s. %s" % [Angler.rank_name(GameState.xp), Angler.RANKS[Angler.rank(GameState.xp)].perk], 6.0)
	ward._set_mode(Ward.Mode.CARD)
	if GameState.released_last:
		ward.hud.toast("The cooler's full, so it goes back in the canal. Sell to Rui, or buy a bigger cooler.", 4.5)
