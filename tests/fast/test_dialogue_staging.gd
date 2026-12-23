extends GdUnitTestSuite
# Talking on foot: the shot sees both of them clear of props and never through the fisher; speakers gesture and
# nod on each word; a menu sits beside them rather than over them

const FAR_QUAY := Vector3(500, 0, 500)
const DT := 1.0 / 60.0

var camera: Camera3D
var barge: Barge
var walker: Walker
var walk_map: WalkMap
var rig: CameraRig

func before_test() -> void:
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
	rig = CameraRig.new(camera, barge, walker, walk_map)
	rig.talk_focus = FAR_QUAY + Vector3(0, 0, -1.5)
	walk_map.add_circle(Vector2(rig.talk_focus.x, rig.talk_focus.z), 0.4)  # The speaker

func _eye() -> Vector3:
	return rig.target(CameraRig.Shot.TALK).origin

func _side_of(eye: Vector3) -> float:
	return signf(eye.x - FAR_QUAY.x)

func test_the_talk_shot_is_side_on_when_both_sides_are_clear() -> void:
	var eye := _eye()
	assert_float(absf(eye.x - FAR_QUAY.x)).is_greater(2.5)

func test_a_lamp_post_in_the_way_sends_the_shot_round_to_the_other_side() -> void:
	var first := _side_of(_eye())
	var middle := (walker.position + rig.talk_focus) / 2.0
	walk_map.add_circle(Vector2(middle.x + first * 1.4, middle.z + 0.3), 0.3)
	assert_float(_side_of(_eye())).is_equal(-first)

func test_the_shot_never_looks_at_the_speaker_through_the_fisher() -> void:
	var head := walker.position + Vector3(0, 1.3, 0)
	var speaker := rig.talk_focus + Vector3(0, 1.3, 0)
	var behind_the_fisher := head + (head - speaker).normalized() * 2.0
	assert_bool(rig.sees_both(behind_the_fisher, speaker, head)).is_false()
	assert_bool(rig.sees_both(_eye(), speaker, head)).is_true()

func test_hemmed_in_on_both_sides_it_looks_over_a_shoulder() -> void:
	var middle := (walker.position + rig.talk_focus) / 2.0
	for side: float in [1.0, -1.0]:
		walk_map.add_circle(Vector2(middle.x + side * 1.4, middle.z + 0.3), 0.3)
	var eye := _eye()
	assert_float(eye.z).is_greater(walker.position.z + 1.0)  # Behind the fisher, looking past them
	assert_bool(rig.sees_both(eye, rig.talk_focus + Vector3(0, 1.3, 0), walker.position + Vector3(0, 1.3, 0))).is_true()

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
	var rui: Node3D = auto_free(FigureKit.make(WardBuilder.RUI_SPEC))
	add_child(rui)
	var idle := FigureIdle.attach(rui, "")
	idle.gesture("point")
	var arm: Node3D = rui.get_meta("segments").upper_arm_r
	var furthest := 0.0
	for frame in roundi(0.6 / DT):
		idle._process(DT)
		furthest = maxf(furthest, arm.rotation.x)
	assert_float(furthest).is_greater(1.0)
	for frame in roundi(1.0 / DT):
		idle._process(DT)
	assert_float(arm.rotation.x).is_equal_approx(0.0, 0.01)

func test_each_voice_blip_nods_the_head_and_it_settles() -> void:
	var rui: Node3D = auto_free(FigureKit.make(WardBuilder.RUI_SPEC))
	add_child(rui)
	var idle := FigureIdle.attach(rui, "")
	var head: Node3D = rui.get_meta("segments").head
	idle.speak()
	var dipped := 0.0
	for frame in roundi(1.0 / DT):
		idle._process(DT)
		dipped = maxf(dipped, absf(head.rotation.x))
	assert_float(dipped).is_greater(0.03)
	assert_float(head.rotation.x).is_equal_approx(0.0, 0.001)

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

func test_in_the_shop_a_menu_beside_rui_moves_her_to_the_left_of_the_shot() -> void:
	var rui := WardShop.at(WardShop.RUI_SPOT) + Vector3(0, 1.3, 0)
	walker.position = WardShop.at(WardShop.DOOR)
	var centred := rig.target(CameraRig.Shot.SHOP)
	rig.menu_beside = true
	var beside := rig.target(CameraRig.Shot.SHOP)
	assert_float((beside.affine_inverse() * rui).x).is_less((centred.affine_inverse() * rui).x - 0.5)

func _rui_idle() -> FigureIdle:
	var rui: Node3D = auto_free(FigureKit.make(WardBuilder.RUI_SPEC))
	add_child(rui)
	return FigureIdle.attach(rui, "")

func _biggest_jump(idle: FigureIdle, seconds: float, seg: String) -> float:
	var node: Node3D = idle.figure.get_meta("segments")[seg]
	var was := node.quaternion
	var jump := 0.0
	for frame in roundi(seconds / DT):
		idle._process(DT)
		jump = maxf(jump, node.quaternion.angle_to(was))
		was = node.quaternion
	return jump

func test_a_line_cut_short_fades_its_gesture_out_rather_than_snapping_the_arm_to_rest() -> void:
	var idle := _rui_idle()
	idle.gesture("point")
	_biggest_jump(idle, 0.5, "upper_arm_r")
	idle.gesture("shrug")
	assert_float(_biggest_jump(idle, 0.5, "upper_arm_r")).is_less(0.15)

func test_a_gesture_during_a_fidget_adds_to_it_rather_than_wiping_it() -> void:
	var idle := _rui_idle()
	idle.fidget = FigureIdle.FIDGETS.visor
	idle._fidget_at = 0.0
	_biggest_jump(idle, 0.8, "upper_arm_r")
	idle.gesture("open_hand")
	assert_float(_biggest_jump(idle, 0.3, "upper_arm_r")).is_less(0.15)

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

func test_nobody_talks_to_pell_behind_the_ramen_sign() -> void:
	var ward: Ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward._start_game(true)
	ward.shore.go("jetty")
	var map := ward.builder.walk_map
	var pell: Vector3 = ward.walking.talker_spots()["courier"]
	map.near_y = pell.y
	var stood := 0
	for out: float in [1.0, 1.5, 1.9]:
		for i: int in 24:
			var at := pell + Vector3.BACK.rotated(Vector3.UP, TAU * i / 24.0) * out
			if not map.can_stand(Vector2(at.x, at.z)):
				continue
			stood += 1
			ward.walker.place(map, at, 0.0)
			ward.camera_rig.talk_focus = pell
			var eye := ward.camera_rig.target(CameraRig.Shot.TALK).origin
			var head := pell + Vector3(0, 1.3, 0)
			var seen_past := Geometry3D.get_closest_point_to_segment(WardPlan.SOUP_SIGN, eye, head)
			assert_float(seen_past.distance_to(WardPlan.SOUP_SIGN)).override_failure_message("%s from %s" % [at, eye]).is_greater(0.75)
			assert_float(eye.distance_to(head)).is_less(5.0)
	assert_int(stood).is_greater(2)
