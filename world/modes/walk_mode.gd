class_name WalkMode
extends WardMode
# Walking the decks ashore, and inside Rui's shop: the stick walks, the right stick turns the camera outside, and
# holding the reel button jogs, and act does the one thing TargetPicker has settled on (talk, the shop door, the stairs between floors, the gangplank back
# aboard). Y opens the ship log, pause the pause menu.

const LOOK_SPEED := 2.4  # Radians a second, turning the camera with the right stick
const AT_THE_COUNTER := 1.8  # Under her awning
const TALK_RADIUS := 2.0
const DOOR_RADIUS := 1.4
const BOARD_RADIUS := 1.6  # How close to the gangplank to step back aboard

var picker := TargetPicker.new()

func process(delta: float, input: WardInput) -> void:
	GameState.advance_time(delta)
	_walk_and_look(delta, input)
	var target := target_now()
	if input.just_pressed("next_target") and picker.in_reach.size() > 1:
		Audio.play_cue("ui_move")
		target = picker.next(ward.walker.position)
	if target.is_empty():
		ward.target_marker.put_out()
		ward.hud.set_prompts([["RT", "Jog"], ["Y", "Ship log"]])
	else:
		ward.show_target(target, picker)
	if input.act_pressed and not target.is_empty():
		target.do.call()
	elif input.just_pressed("fish_log"):
		ward.open_log()
	elif input.just_pressed("pause"):
		ward.open_menu(PauseMenu.new(ward))

# The stick walks relative to the camera; the right stick turns the camera outside
func _walk_and_look(delta: float, input: WardInput) -> void:
	var camera_rig := ward.camera_rig
	var walker := ward.walker
	walker.jogging = Input.is_action_pressed("reel")
	walker.walk(input.stick().rotated(-camera_rig.yaw), delta)
	if ward.shore.inside:
		return
	var look := Input.get_axis("look_left", "look_right")
	if absf(look) > 0.05:
		camera_rig.yaw -= look * LOOK_SPEED * delta
	elif walker.speed() > 0.5 and absf(angle_difference(camera_rig.yaw, walker.heading)) < 1.8:
		# Drift round behind the fisher while walking, but never swing round to face them
		camera_rig.yaw = lerp_angle(camera_rig.yaw, walker.heading, clampf(delta * 0.8, 0.0, 1.0))

# What A does from here, or {}
func target_now() -> Dictionary:
	return picker.choose(ward.walker.position, ward.walker.heading, _offers())

# Everything A could do on this floor
func _offers() -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var here := ward.walker.position
	var talkers := talker_spots()
	for id: String in talkers:
		var at: Vector3 = talkers[id]
		if absf(at.y - here.y) < WardDecks.STOREY:
			offers.append({"id": id, "text": "Talk to " + talker_name(id), "from": at, "reach": TALK_RADIUS, "at": at, "tall": AT_THE_COUNTER if id == "rui" else TargetMarker.ABOVE_HEAD, "do": talk_on_foot.bind(id)})
	if ward.shore.inside:
		var out := WardShop.at(WardShop.DOOR)
		offers.append({"id": "door", "text": "Go outside", "from": out, "reach": DOOR_RADIUS, "at": out, "do": _through_the_door})
		return offers
	var door := WardPlaces.rui_door()
	if absf(door.y - here.y) < WardDecks.STEP_UP:
		offers.append({"id": "door", "text": "Go into Auntie Rui's", "from": door, "reach": DOOR_RADIUS, "at": door, "do": _through_the_door})
	if ward.shore.is_ashore():
		var step: Vector3 = WardPlaces.DOCKS[ward.shore.dock].step
		if absf(step.y - here.y) < WardDecks.STEP_UP:
			offers.append({"id": "gangplank", "text": "Board the barge", "from": step, "reach": BOARD_RADIUS, "at": ward.shore.plank_top, "light": step,
				"do": func() -> void:
					Audio.play_cue("ui_select")
					ward.docking.depart()})
	for link: Dictionary in ward.builder.walk_map.links_from(here.y):
		offers.append({"id": link.text + str(link.at), "text": link.text, "from": link.at, "reach": link.radius, "at": link.at, "do": take.bind(link)})
	return offers

func _through_the_door() -> void:
	Audio.play_cue("ui_select")
	ward.blink_to(ward.shore.leave_shop if ward.shore.inside else ward.shore.enter_shop)

func talker_spots() -> Dictionary:
	var spots := {"rui": ward.builder.locals.rui.global_position, "hex": ward.builder.locals.hex.global_position,
		"regular": WardShop.at(WardShop.REGULAR)}
	var passersby := WardPlaces.passersby()
	for id: String in passersby:
		spots[id] = passersby[id][0]
	return spots

func talker_name(id: String) -> String:
	match id:
		"rui":
			return "Auntie Rui"
		"hex":
			return "Hex"
	return Story.PASSERBY_NAMES.get(id, "them")

func talk_on_foot(id: String) -> void:
	# Turn to face each other
	ward.camera_rig.talk_focus = talker_spots()[id]
	var to_talker: Vector3 = ward.camera_rig.talk_focus - ward.walker.global_position
	if Vector2(to_talker.x, to_talker.z).length() > 0.1:
		ward.walker.heading = atan2(-to_talker.x, -to_talker.z)
		ward.walker.velocity = Vector3.ZERO
		if id in ["rui", "hex"]:
			ward.local_idle(id).face(FigureIdle.yaw_toward(ward.builder.locals[id].global_position, ward.walker.global_position))
	if id in ["rui", "hex", "yuki"]:
		ward.talk_to(id)
	else:
		ward.play_dialogue(Story.passerby(id), ward._resume_free)

func take(link: Dictionary) -> void:
	Audio.play_cue(link.cue)
	ward.blink_to(func() -> void:
		ward.walker.place(ward.builder.walk_map, link.to, link.facing)
		ward.camera_rig.yaw = ward.camera_rig.clear_yaw(link.facing)
		ward.snap_camera())
