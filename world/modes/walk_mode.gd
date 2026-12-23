class_name WalkMode
extends WardMode
# Walking the decks ashore, and inside Rui's shop: the stick walks, the right stick turns the camera outside, and
# act does whatever's nearest (talk, the shop door, the stairs between floors, the gangplank back aboard). Y opens the ship log, pause the
# pause menu.

const LOOK_SPEED := 2.4  # Radians a second, turning the camera with the right stick
const TALK_RADIUS := 2.0
const DOOR_RADIUS := 1.4
const BOARD_RADIUS := 1.6  # How close to the gangplank to step back aboard

func process(delta: float, input: WardInput) -> void:
	GameState.advance_time(delta)
	_walk_and_look(delta, input)
	var talker := nearest_talker()
	_show_prompts(talker)
	if input.act_pressed:
		if talker != "":
			talk_on_foot(talker)
		elif at_door():
			Audio.play_cue("ui_select")
			ward.blink_to(ward.shore.leave_shop if ward.shore.inside else ward.shore.enter_shop)
		elif at_gangplank():
			Audio.play_cue("ui_select")
			ward.docking.depart()
		elif not way_up_or_down().is_empty():
			take(way_up_or_down())
	elif input.just_pressed("fish_log"):
		ward.open_log()
	elif input.just_pressed("pause"):
		ward.open_menu(PauseMenu.new(ward))

# The stick walks relative to the camera; the right stick turns the camera outside
func _walk_and_look(delta: float, input: WardInput) -> void:
	var camera_rig := ward.camera_rig
	var walker := ward.walker
	walker.walk(input.stick().rotated(-camera_rig.yaw), delta)
	if ward.shore.inside:
		return
	var look := Input.get_axis("look_left", "look_right")
	if absf(look) > 0.05:
		camera_rig.yaw -= look * LOOK_SPEED * delta
	elif walker.speed() > 0.5 and absf(angle_difference(camera_rig.yaw, walker.heading)) < 1.8:
		# Drift round behind the fisher while walking, but never swing round to face them
		camera_rig.yaw = lerp_angle(camera_rig.yaw, walker.heading, clampf(delta * 0.8, 0.0, 1.0))

func _show_prompts(talker: String) -> void:
	var prompts := []
	if talker != "":
		prompts.append(["A", "Talk to " + talker_name(talker)])
	elif at_door():
		prompts.append(["A", "Go outside" if ward.shore.inside else "Go into Auntie Rui's"])
	elif at_gangplank():
		prompts.append(["A", "Board the barge"])
	elif not way_up_or_down().is_empty():
		prompts.append(["A", way_up_or_down().text])
	prompts.append(["Y", "Ship log"])
	ward.hud.set_prompts(prompts)

# Who's close enough to talk to on foot: Rui, Hex, or one of the locals on the quays (or the regular in the shop)
func nearest_talker() -> String:
	var here := ward.walker.global_position
	var nearest := ""
	var nearest_distance := TALK_RADIUS
	var spots := talker_spots()
	for id: String in spots:
		var spot: Vector3 = spots[id]
		var distance := Vector2(spot.x, spot.z).distance_to(Vector2(here.x, here.z))
		if distance < nearest_distance and absf(spot.y - here.y) < WardDecks.STOREY:
			nearest = id
			nearest_distance = distance
	return nearest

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

# The stairwell door or ladder in reach, or {}
func way_up_or_down() -> Dictionary:
	return {} if ward.shore.inside else ward.builder.walk_map.link_near(ward.walker.position)

func take(link: Dictionary) -> void:
	Audio.play_cue(link.cue)
	ward.blink_to(func() -> void:
		ward.walker.place(ward.builder.walk_map, link.to, link.facing)
		ward.camera_rig.yaw = ward.camera_rig.clear_yaw(link.facing)
		ward.snap_camera())

func at_door() -> bool:
	var here := Vector2(ward.walker.position.x, ward.walker.position.z)
	if ward.shore.inside:
		var door := WardShop.at(WardShop.DOOR)
		return here.distance_to(Vector2(door.x, door.z)) < DOOR_RADIUS
	return ward.walker.position.distance_to(WardPlaces.rui_door()) < DOOR_RADIUS

func at_gangplank() -> bool:
	if ward.shore.inside or not ward.shore.is_ashore():
		return false
	var step: Vector3 = WardPlaces.DOCKS[ward.shore.dock].step
	return step.distance_to(ward.walker.position) < BOARD_RADIUS
