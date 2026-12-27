class_name WalkMode
extends ZoneMode
# On foot: the stick walks, holding the reel button jogs, and act does the one thing TargetPicker has settled on.
# Pressing the right stick outside stands still and looks out of the fisher's own eyes until it's pressed again. Y opens the
# ship log, pause the pause menu.

const TALK_RADIUS := 2.0

var picker := TargetPicker.new()
var first_person := false

func process(delta: float, input: WardInput) -> void:
	zone.pass_time(delta)
	if input.just_pressed("first_person") and not zone.is_indoors():
		_set_first_person(not first_person)
	elif first_person and input.just_pressed("back"):
		_set_first_person(false)
	if first_person:
		zone.walker.heading = zone.camera_rig.yaw
		zone.hud.set_prompts([["R3", "Stop looking"]])
		if input.just_pressed("pause"):
			zone.open_menu(PauseMenu.new(zone))
		return
	_walk(delta, input)
	var target := target_now()
	if input.just_pressed("next_target") and picker.in_reach.size() > 1:
		Audio.play_cue("ui_move")
		target = picker.next(zone.walker.position)
	if target.is_empty():
		zone.target_marker.put_out()
		zone.hud.set_prompts([["RT", "Jog"], ["R3", "Look"]] + ([["Y", "Ship log"]] if zone.has_old_game() else []))
	else:
		zone.show_target(target, picker)
	if input.act_pressed and not target.is_empty():
		target.do.call()
	elif input.just_pressed("fish_log") and zone.has_old_game():
		zone.open_log()
	elif input.just_pressed("pause"):
		zone.open_menu(PauseMenu.new(zone))

func exit() -> void:
	if first_person:
		_set_first_person(false)

func _set_first_person(on: bool) -> void:
	first_person = on
	Audio.play_cue("ui_move")
	zone.walker.velocity = Vector3.ZERO
	zone.walker.body.visible = not on
	zone.target_marker.put_out()
	zone.camera_rig.look(Vector2.ZERO, zone.camera_shot(), 0.0)
	zone.snap_camera()

# The stick walks relative to the camera
func _walk(delta: float, input: WardInput) -> void:
	zone.walker.jogging = Input.is_action_pressed("reel")
	zone.walker.walk(input.stick().rotated(-zone.camera_rig.yaw), delta)

# What A does from here, or {}
func target_now() -> Dictionary:
	return picker.choose(zone.walker.position, zone.walker.heading, _offers())

# Everything A could do from here
func _offers() -> Array[Dictionary]:
	return []

func talker_spots() -> Dictionary:
	return {}

func talker_name(id: String) -> String:
	match id:
		"rui":
			return "Auntie Rui"
		"hex":
			return "Hex"
	return Story.PASSERBY_NAMES.get(id, "them")

func talk_on_foot(id: String) -> void:
	# Turn to face each other
	zone.camera_rig.talk_focus = talker_spots()[id]
	var to_talker: Vector3 = zone.camera_rig.talk_focus - zone.walker.global_position
	if Vector2(to_talker.x, to_talker.z).length() > 0.1:
		zone.walker.heading = atan2(-to_talker.x, -to_talker.z)
		zone.walker.velocity = Vector3.ZERO
		if id in ["rui", "hex"]:
			zone.local_idle(id).face(FigureIdle.yaw_toward(zone.locals[id].global_position, zone.walker.global_position))
	if id in ["rui", "hex", "yuki"]:
		zone.talk_to(id)
	else:
		zone.play_dialogue(zone.passerby(id), zone._resume_free)

func take(link: Dictionary) -> void:
	Audio.play_cue(link.cue)
	zone.blink_to(func() -> void:
		zone.walker.place(zone.walk_map, link.to, link.facing)
		zone.camera_rig.yaw = zone.camera_rig.clear_yaw(link.facing)
		zone.snap_camera())
