class_name RoamMode
extends WardMode
# Sailing the barge: the triggers are the throttle and the stick the rudder, the HUD names where you are, and act does the one thing TargetPicker has settled
# on (step ashore, talk, fish from the bow). X opens the cabin, Y the ship log, and pause the pause menu.

const TERMINAL_SPEED := 0.5  # Slower than this (m/s) the barge is near enough stopped to step aft to the terminal
const AFTER_TALK := 0.5  # Seconds after a dialogue that A won't step aft: a press too many was meant for the talk
const LANDMARK_TOPS := {"canal": 3.6, "market": 4.6, "drain": 4.4, "arcade": 3.6, "floodgate": 4.6, "estuary": 5.4}
const LOCAL_PLACE_NAMES := {"rui": "Auntie Rui's", "hex": "Hex // Repair"}

var after_talk_left := 0.0
var picker := TargetPicker.new()
var _named: Array = []  # The places in reach that have been named, so each is named once as you arrive
var last_region := ""
var last_phase := Clock.Phase.DUSK  # So dusk is announced as it falls, not at the start of a new game

func process(delta: float, input: WardInput) -> void:
	after_talk_left = maxf(after_talk_left - delta, 0.0)
	GameState.advance_time(delta)
	ward.barge.drive(input.rudder(), input.throttle(), delta)
	var phase := GameState.phase()
	_announce_dusk(phase)
	var target := picker.choose(ward.barge.position, ward.barge.heading, _offers(phase))
	if input.just_pressed("next_target") and picker.in_reach.size() > 1:
		Audio.play_cue("ui_move")
		target = picker.next(ward.barge.position)
	_show_target(target, picker)
	_name_where_you_are(target)
	if input.act_pressed:
		if not target.is_empty():
			target.do.call()
		elif _can_step_aft() and after_talk_left <= 0.0:
			ward.open_terminal()
	elif input.just_pressed("rest"):
		Audio.play_cue("ui_select")
		ward.open_menu(CabinMenu.new(ward))
	elif input.just_pressed("fish_log"):
		ward.open_log()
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
		ward.hud.toast("Dusk. Moor at a fishing spot for the night, or go out hauling from the cabin.", 5.0)
	last_phase = phase

# Everything A could do from somewhere round here
func _offers(phase: Clock.Phase) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	for dock: String in WardPlaces.DOCKS:
		var d: Dictionary = WardPlaces.DOCKS[dock]
		offers.append({"id": dock, "text": "Step ashore at " + String(d.name), "from": d.barge, "reach": Ashore.DOCK_RADIUS, "at": d.step,
			"do": func() -> void:
				Audio.play_cue("ui_select")
				ward.docking.arrive(dock)})
	for local: String in ward.locals_to_hail():
		var at := WardPlaces.local(local)
		offers.append({"id": local, "text": "Talk to " + ("Auntie Rui" if local == "rui" else "Hex"), "from": at, "reach": Ward.LOCAL_RADIUS,
			"at": at, "do": ward.talk_to.bind(local)})
	for spot: String in WardPlaces.SPOTS:
		var offer := _at_a_spot(spot, phase)
		offer.merge({"id": spot, "from": WardPlaces.SPOTS[spot], "reach": Ward.SPOT_RADIUS, "at": WardPlaces.SPOTS[spot], "faces": false,
			"light": WardPlaces.LANDMARKS[spot], "tall": LANDMARK_TOPS[spot], "wide": 2.2})
		offers.append(offer)
	return offers

func _at_a_spot(spot: String, phase: Clock.Phase) -> Dictionary:
	var place: String = FishDb.SPOT_NAMES[spot]
	if phase == Clock.Phase.DUSK and not Upgrades.can_moor_at(GameState.upgrades, spot):
		return {"text": "Needs a " + Upgrades.engine_needed_for(spot), "do": func() -> void:
			Audio.play_cue("ui_deny")
			ward.hud.toast("The %s can't hold the barge here all night. Hex can fit a %s." % [
				Upgrades.current(GameState.upgrades, "engine").name.to_lower(), Upgrades.engine_needed_for(spot)], 5.0)}
	if phase == Clock.Phase.DUSK:
		return {"text": "Spend the night at " + place, "do": ward.start_night.bind(spot)}
	if _dive_waits(spot):
		return {"text": "Use the terminal", "do": ward.open_terminal}  # At tonight's site: the terminal's SIGNAL TRACE
	return {"text": "Fish at " + place, "do": ward.start_fishing}

# Until the barge is under way
func _helm_prompts() -> Array:
	return [] if ward.barge.velocity.length() > 0.3 else [["THROTTLE", "Throttle"], ["ASTERN", "Astern"]]

# The one prompt while there's something to act on, with a way to the next thing when there are more
func _show_target(target: Dictionary, among: TargetPicker) -> void:
	if not target.is_empty():
		ward.show_target(target, among, _helm_prompts())
		return
	ward.target_marker.put_out()
	var prompts := []
	if _can_step_aft():
		prompts.append(["A", "Use the terminal"])  # Nothing else in reach and the barge stopped: step aft to it
	prompts.append(["X", "Cabin"])
	prompts.append(["Y", "Ship log"])
	ward.hud.set_prompts(prompts + _helm_prompts())

# Names the place as you arrive, and the larger parts of the map as you sail between them
func _name_where_you_are(target: Dictionary) -> void:
	var near := picker.in_reach.map(func(offer: Dictionary) -> String: return offer.id)
	_named = _named.filter(func(id: String) -> bool: return id in near)
	var place: String = target.get("id", "")
	if place != "" and place not in _named:
		_named.append(place)
		if WardPlaces.DOCKS.has(place):
			ward.hud.show_place(place, WardPlaces.DOCKS[place].name)
		else:
			ward.hud.show_place(place, LOCAL_PLACE_NAMES.get(place, FishDb.SPOT_NAMES.get(place, "")))
		if WardPlaces.SPOTS.has(place) and Upgrades.sonar(GameState.upgrades) >= 2:
			ward.hud.toast(ward.sonar_report(place), 5.0)
	var region := WardPlaces.region_at(ward.barge.position)
	if region != last_region and place == "":
		last_region = region
		ward.hud.show_place(region, WardPlaces.REGION_NAMES[region])
