extends GameSuite
# Talking on foot: the shot sees both of them clear of props and never through the fisher; speakers gesture and
# nod on each word; a menu sits beside them rather than over them

const FAR_QUAY := Vector3(500, 0, 500)
const DT := 1.0 / 60.0

var camera: Camera3D
var barge: Barge
var walker: Walker
var walk_map: WalkMap
var rig: HomeCamera

func before_test() -> void:
	super()
	camera = auto_free(Camera3D.new())
	add_child(camera)
	barge = auto_free(Barge.new())
	add_child(barge)
	barge.position = FAR_QUAY + Vector3(60, 0, 60)
	walker = auto_free(Walker.new())
	add_child(walker)
	walk_map = WalkMap.new(0.0)
	walk_map.add_area(Rect2(480, 480, 40, 40))
	walker.position = FAR_QUAY
	walker.map = walk_map
	rig = HomeCamera.new(camera, barge, walker)
	rig.talk_focus = FAR_QUAY + Vector3(0, 0, -1.5)
	walk_map.add_circle(Vector2(rig.talk_focus.x, rig.talk_focus.z), 0.4)  # The speaker

func _eye() -> Vector3:
	return rig.target(CameraRig.Shot.TALK).origin

func _stand_a_post(at: Vector3) -> void:
	rig.solids.append(AABB(at - Vector3(0.3, 0, 0.3), Vector3(0.6, 3.0, 0.6)))

func _side_of(eye: Vector3) -> float:
	return signf(eye.x - FAR_QUAY.x)

func test_the_talk_shot_is_side_on_when_both_sides_are_clear() -> void:
	var eye := _eye()
	assert_float(absf(eye.x - FAR_QUAY.x)).is_greater(2.5)

func test_a_post_in_the_way_sends_the_shot_round_to_the_other_side() -> void:
	var first := _side_of(_eye())
	var middle := (walker.position + rig.talk_focus) / 2.0
	_stand_a_post(middle + Vector3(first * 1.4, 0, 0.3))
	assert_float(_side_of(_eye())).is_equal(-first)

func test_the_shot_never_looks_at_the_speaker_through_the_fisher() -> void:
	var head := walker.position + Vector3(0, 1.3, 0)
	var speaker := rig.talk_focus + Vector3(0, 1.3, 0)
	assert_float(HomeCamera._distance_to_segment(head, _eye(), speaker)).is_greater(HomeCamera.FISHER_CLEARANCE)

func test_hemmed_in_on_both_sides_it_looks_over_a_shoulder() -> void:
	var middle := (walker.position + rig.talk_focus) / 2.0
	for side: float in [1.0, -1.0]:
		_stand_a_post(middle + Vector3(side * 1.4, 0, 0.3))
	var eye := _eye()
	assert_float(eye.z).is_greater(walker.position.z + 1.0)  # Behind the fisher, looking past them
	for person: Vector3 in [rig.talk_focus, walker.position]:
		assert_bool(rig._sees(eye, person + Vector3(0, 1.3, 0))).is_true()

func test_a_menu_beside_them_puts_the_pair_on_the_left_of_the_shot() -> void:
	var middle := (walker.position + rig.talk_focus) / 2.0 + Vector3(0, 1.3, 0)
	var centred := rig.target(CameraRig.Shot.TALK)
	assert_float((centred.affine_inverse() * middle).x).is_equal_approx(0.0, 0.01)
	rig.menu_beside = true
	var beside := rig.target(CameraRig.Shot.TALK)
	assert_float((beside.affine_inverse() * middle).x).is_less(-0.5)

func test_a_line_that_names_its_gesture_gets_it_and_the_rest_are_picked_by_their_words() -> void:
	assert_str(FigureIdle.gesture_for({"text": "Over there.", "gesture": "point"})).is_equal("point")
	var line := {"text": "Fish don't care who's asking."}
	assert_str(FigureIdle.gesture_for(line)).is_equal(FigureIdle.gesture_for(line.duplicate()))
	var seen := {}
	for i in 40:
		seen[FigureIdle.gesture_for({"text": "line %d" % i})] = true
	assert_int(seen.size()).is_equal(FigureIdle.GESTURES.size())

func test_a_gesture_plays_and_comes_back_to_rest() -> void:
	for id: String in Home.FIDGETS:
		var local := await HarbourActor.local(self, id)
		local.idle.gesture("point")
		var furthest := [0.0]
		await local.run(0.6, func() -> void: furthest[0] = maxf(furthest[0], local.swung("RightUpperArm")))
		assert_float(furthest[0]).override_failure_message("%s: %.2f" % [id, furthest[0]]).is_greater(0.9)
		await local.run(1.0)
		assert_float(local.swung("RightUpperArm")).override_failure_message(id).is_less(0.1)

func test_each_voice_blip_nods_the_head_and_it_settles() -> void:
	for id: String in Home.FIDGETS:
		var local := await HarbourActor.local(self, id)
		local.idle.speak()
		var dipped := [0.0]
		await local.run(1.0, func() -> void: dipped[0] = minf(dipped[0], local.turned("Head").x))
		assert_float(dipped[0]).override_failure_message(id).is_less(-0.03)
		assert_float(local.turned("Head").x).override_failure_message(id).is_equal_approx(0.0, 0.02)

func test_at_home_whoever_has_the_line_gestures_and_nods_and_the_other_does_not() -> void:
	var home: Home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home._start_game(true)
	var cast := {HomeTalk.name_of("rui"): HarbourActor.new(home.locals.rui), HomeTalk.name_of("hex"): HarbourActor.new(home.locals.hex)}
	for who: String in cast:
		var other: HarbourActor = cast[HomeTalk.name_of("hex" if who == HomeTalk.name_of("rui") else "rui")]
		var speaker: HarbourActor = cast[who]
		await speaker.mark()
		await other.mark()
		home.play_dialogue([{"who": who, "text": "Over there.", "gesture": "point"}], home._resume_free)
		var most := {"arm": 0.0, "nod": 0.0, "other arm": 0.0, "other nod": 0.0}
		await speaker.run(1.0, func() -> void:
			most["arm"] = maxf(most["arm"], speaker.swung("RightUpperArm"))
			most["nod"] = minf(most["nod"], speaker.turned("Head").x)
			most["other arm"] = maxf(most["other arm"], other.swung("RightUpperArm"))
			most["other nod"] = minf(most["other nod"], other.turned("Head").x))
		assert_float(most["arm"]).override_failure_message("%s %s" % [who, most]).is_greater(0.9)
		assert_float(most["nod"]).override_failure_message("%s %s" % [who, most]).is_less(-0.04)
		assert_float(most["other arm"]).override_failure_message("%s %s" % [who, most]).is_less(0.1)
		assert_float(most["other nod"]).override_failure_message("%s %s" % [who, most]).is_greater(-0.02)
		await speaker.run(1.0)

func test_the_dialogue_box_says_when_each_line_starts_and_when_it_voices() -> void:
	var box: DialogueBox = auto_free(DialogueBox.new())
	add_child(box)
	var started: Array = []
	var voiced: Array = []
	box.line_started.connect(func(line: Dictionary) -> void: started.append(line.text))
	box.voiced.connect(func(who: String) -> void: voiced.append(who))
	box.play([{"who": "Hex", "text": "Bring me the drive."}, {"who": "Hex", "text": "Quietly."}])
	for frame in 30:
		box._process(DT)
	assert_array(started).contains_exactly(["Bring me the drive."])
	assert_bool(voiced.size() > 0 and voiced.all(func(w: String) -> bool: return w == "Hex")).is_true()
	box.advance()
	box.advance()
	assert_array(started).contains_exactly(["Bring me the drive.", "Quietly."])

func test_a_docked_menu_sits_on_the_right_of_the_screen() -> void:
	var menu: ChoiceMenu = auto_free(ChoiceMenu.new())
	add_child(menu)
	menu.dock_right(true)
	menu.open("Bait & noodles", [{"id": "a", "text": "Sell"}])
	assert_float(menu.anchor_left).is_equal(1.0)
	menu.dock_right(false)
	assert_float(menu.anchor_left).is_equal(0.5)

# The most the right arm turns in any one frame
func _biggest_jump(local: HarbourActor, seconds: float) -> float:
	var last := [local.at("RightUpperArm").basis.get_rotation_quaternion(), 0.0]
	await local.run(seconds, func() -> void:
		var now := local.at("RightUpperArm").basis.get_rotation_quaternion()
		last[1] = maxf(last[1], now.angle_to(last[0]))
		last[0] = now)
	return last[1]

func test_a_line_cut_short_fades_its_gesture_out_rather_than_snapping_the_arm_to_rest() -> void:
	for id: String in Home.FIDGETS:
		var local := await HarbourActor.local(self, id)
		local.idle.gesture("point")
		await local.run(0.5)
		local.idle.gesture("shrug")
		assert_float(await _biggest_jump(local, 0.5)).override_failure_message(id).is_less(0.15)

func test_a_gesture_during_a_fidget_adds_to_it_rather_than_wiping_it() -> void:
	for id: String in Home.FIDGETS:
		var local := await HarbourActor.local(self, id)
		local.idle._fidget_at = 0.0
		await local.run(0.8)
		assert_float(local.swung("RightUpperArm")).override_failure_message(id).is_greater(0.2)
		local.idle.gesture("open_hand")
		assert_float(await _biggest_jump(local, 0.3)).override_failure_message(id).is_less(0.15)

func test_a_short_menu_after_a_long_one_is_its_own_size() -> void:
	var menu: ChoiceMenu = auto_free(ChoiceMenu.new())
	add_child(menu)
	var many := []
	for i in 14:
		many.append({"id": str(i), "text": "Row %d" % i})
	menu.dock_right(true)
	menu.open("Gear", many)
	await get_tree().process_frame
	await get_tree().process_frame
	var tall := menu.size.y
	menu.dock_right(true)
	menu.open("Rui", many.slice(0, 3))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(menu.size.y).is_less(tall - 200.0)
