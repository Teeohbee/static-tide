class_name RoamMode
extends WardMode
# Sailing the barge: the stick steers, the HUD names where you are, and act does whatever's nearest (step ashore,
# talk, fish from the bow). X opens the cabin, Y the fish log, and pause the pause menu.

const TERMINAL_SPEED := 0.5  # Slower than this (m/s) the barge is near enough stopped to step aft to the terminal
const AFTER_TALK := 0.5  # Seconds after a dialogue that A won't step aft: a press too many was meant for the talk
const LOCAL_PLACE_NAMES := {"rui": "Auntie Rui's", "hex": "Hex // Repair"}

var after_talk_left := 0.0
var last_place := ""  # The dock, local or spot last named, so each is named once as you arrive
var last_region := ""
var last_phase := Clock.Phase.DUSK  # So dusk is announced as it falls, not at the start of a new game

func process(delta: float, input: WardInput) -> void:
	after_talk_left = maxf(after_talk_left - delta, 0.0)
	GameState.advance_time(delta)
	# The stick steers relative to the camera, which follows the barge: up goes forward, left turns left
	ward.barge.drive(input.stick().rotated(-ward.camera_rig.yaw), delta)
	var spot := ward.nearest_spot()
	var local := ward.nearest_local()
	var dock := ward.shore.nearest_dock()
	var phase := GameState.phase()
	_announce_dusk(phase)
	_show_prompts(dock, local, spot, phase)
	_name_where_you_are(dock, local, spot)
	if input.act_pressed:
		if dock != "":
			Audio.play_cue("ui_select")
			ward.docking.arrive(dock)
		elif local != "":
			ward.talk_to(local)
		elif spot != "" and phase == Clock.Phase.DUSK and not Upgrades.can_moor_at(GameState.upgrades, spot):
			Audio.play_cue("ui_deny")
			ward.hud.toast("The %s can't hold the barge here all night. Hex can fit a %s." % [
				Upgrades.current(GameState.upgrades, "engine").name.to_lower(), Upgrades.engine_needed_for(spot)], 5.0)
		elif spot != "" and phase == Clock.Phase.DUSK:
			ward.start_night(spot)
		elif _dive_waits(spot):
			ward.open_terminal()  # At tonight's site: the terminal's SIGNAL TRACE
		elif spot != "":
			ward.start_fishing()
		elif _can_step_aft() and after_talk_left <= 0.0:
			ward.open_terminal()
	elif input.just_pressed("rest"):
		Audio.play_cue("ui_select")
		ward.open_menu(CabinMenu.new(ward))
	elif input.just_pressed("fish_log"):
		Audio.play_cue("ui_select")
		ward.fish_log.open()
		ward._set_mode(Ward.Mode.LOG)
	elif input.just_pressed("pause"):
		ward.open_menu(PauseMenu.new(ward))

# Tonight's dive has first call on its site until the hauls are done, unless a story fish is there to be caught
func _dive_waits(spot: String) -> bool:
	var dive := GameState.dive_at(spot)
	return dive != null and not dive.is_over() and not FishDb.story_fish_waiting(spot, GameState.hour,
		GameState.caught, GameState.flags, GameState.conditions())

# Only with the barge near enough stopped, so a stray A at speed doesn't hand the controls away. The cabin's
# "Use the terminal" row works anywhere.
func _can_step_aft() -> bool:
	return ward.barge.velocity.length() < TERMINAL_SPEED

func _announce_dusk(phase: Clock.Phase) -> void:
	if phase == Clock.Phase.DUSK and last_phase == Clock.Phase.DAY:
		ward.hud.toast("Dusk. Sail to a fishing spot and moor there for the night.", 5.0)
	last_phase = phase

func _show_prompts(dock: String, local: String, spot: String, phase: Clock.Phase) -> void:
	var prompts := []
	if dock != "":
		prompts.append(["A", "Step ashore"])
	elif local != "":
		prompts.append(["A", "Talk to " + ("Auntie Rui" if local == "rui" else "Hex")])
	elif spot != "" and phase == Clock.Phase.DUSK and not Upgrades.can_moor_at(GameState.upgrades, spot):
		prompts.append(["A", "Needs a " + Upgrades.engine_needed_for(spot)])
	elif spot != "" and phase == Clock.Phase.DUSK:
		prompts.append(["A", "Spend the night here"])
	elif _dive_waits(spot):
		prompts.append(["A", "Use the terminal"])
	elif spot != "":
		prompts.append(["A", "Fish here"])
	elif _can_step_aft():
		prompts.append(["A", "Use the terminal"])  # Nothing else in reach and the barge stopped: step aft to it
	prompts.append(["X", "Cabin"])
	prompts.append(["Y", "Fish log"])
	ward.hud.set_prompts(prompts)

# Names the place as you arrive, and the larger parts of the map as you sail between them
func _name_where_you_are(dock: String, local: String, spot: String) -> void:
	var place := dock if dock != "" else (local if local != "" else spot)
	if dock != "" and place != last_place:
		ward.hud.show_place(dock, WardBuilder.DOCKS[dock].name)
	elif place != last_place and place != "":
		ward.hud.show_place(place, LOCAL_PLACE_NAMES.get(place, FishDb.SPOT_NAMES.get(place, "")))
		if spot != "" and local == "" and Upgrades.sonar(GameState.upgrades) >= 2:
			ward.hud.toast(ward.sonar_report(spot), 5.0)
	last_place = place
	var region := WardBuilder.region_at(ward.barge.position)
	if region != last_region and place == "":
		last_region = region
		ward.hud.show_place(region, WardBuilder.REGION_NAMES[region])
