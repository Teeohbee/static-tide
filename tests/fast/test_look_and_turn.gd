extends GameSuite
# Rui and Hex turn to face you with the head leading and watch you while you're near; crowds sway, and nobody moves in
# step

func test_the_head_turns_toward_someone_near_and_in_front() -> void:
	var look := FigureIdle.head_look(0.0, Vector3(0, 1.55, 0), Vector3(-1.0, 1.55, -2.0))
	assert_float(look.x).is_equal_approx(atan2(1.0, 2.0), 0.001)
	assert_float(look.y).is_equal_approx(0.0, 0.001)

func test_the_head_tips_up_to_someone_taller_and_down_to_someone_shorter() -> void:
	assert_float(FigureIdle.head_look(0.0, Vector3(0, 1.4, 0), Vector3(0, 1.8, -2.0)).y).is_greater(0.1)
	assert_float(FigureIdle.head_look(0.0, Vector3(0, 1.8, 0), Vector3(0, 1.2, -2.0)).y).is_less(-0.1)

func test_nobody_behind_or_far_off_is_watched() -> void:
	assert_vector(FigureIdle.head_look(0.0, Vector3(0, 1.55, 0), Vector3(0, 1.55, 2.0))).is_equal(Vector2.ZERO)
	assert_vector(FigureIdle.head_look(0.0, Vector3(0, 1.55, 0), Vector3(0, 1.55, -FigureIdle.LOOK_RANGE - 0.5))).is_equal(Vector2.ZERO)
	assert_vector(FigureIdle.head_look(0.0, Vector3(0, 1.55, 0), Vector3.INF)).is_equal(Vector2.ZERO)

func test_the_head_never_turns_past_its_limit() -> void:
	var look := FigureIdle.head_look(0.0, Vector3(0, 1.55, 0), Vector3(-2.0, 1.55, -0.8))
	assert_float(look.x).is_equal(FigureIdle.LOOK_LIMIT.x)

func test_a_named_local_turns_to_face_you_in_about_a_third_of_a_second_head_first() -> void:
	for id: String in Home.FIDGETS:
		var local := await HarbourActor.local(self, id)
		local.idle.face(PI * 0.5)
		await local.run(0.1)
		var body := local.figure.rotation.y
		assert_float(body).override_failure_message(id).is_between(0.1, PI * 0.5 - 0.3)
		assert_float(local.turned("Head").y).override_failure_message(id).is_greater(0.3)  # Already looking where the body is still turning
		await local.run(0.3)
		assert_float(local.figure.rotation.y).override_failure_message(id).is_equal_approx(PI * 0.5, 0.1)
		await local.run(1.0)
		assert_float(local.turned("Head").y).override_failure_message(id).is_equal_approx(0.0, 0.1)

func test_facing_instantly_puts_the_body_straight_there() -> void:
	var rui := await HarbourActor.local(self, "rui")
	rui.idle.face(1.0, true)
	assert_float(rui.figure.rotation.y).is_equal(1.0)

func test_a_named_local_watches_you_walk_past_and_lets_you_go() -> void:
	for id: String in Home.FIDGETS:
		var local := await HarbourActor.local(self, id)
		local.idle.look_target = Vector3(-1.5, 1.6, -2.0)
		await local.run(1.0)
		assert_float(local.turned("Head").y).override_failure_message(id).is_greater(0.4)
		local.idle.look_target = Vector3(1.5, 1.6, -2.0)
		await local.run(1.0)
		assert_float(local.turned("Head").y).override_failure_message(id).is_less(-0.4)
		local.idle.look_target = Vector3(0, 1.6, 3.0)
		await local.run(1.0)
		assert_float(local.turned("Head").y).override_failure_message(id).is_equal_approx(0.0, 0.1)

func _at_home() -> Home:
	var home: Home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home._start_game(true)
	return home

# As near as they can be reached over the counter, so far round from the way they face
func _stand_by(home: Home, figure: Node3D, round_from_front: float) -> void:
	var at := figure.global_position + Vector3.FORWARD.rotated(Vector3.UP, figure.rotation.y + round_from_front) * 2.4
	home.walker.place(home.walk_map, at, 0.0)

func test_at_home_whoever_you_talk_to_turns_to_you() -> void:
	for id: String in Home.FIDGETS:
		var home := _at_home()
		var local := HarbourActor.new(home.locals[id])
		_stand_by(home, local.figure, 0.6)
		home.walking.talk_on_foot(id)
		await local.run(1.0)
		var toward := FigureIdle.yaw_toward(local.figure.global_position, home.walker.global_position)
		assert_float(angle_difference(local.figure.rotation.y, toward)).override_failure_message(id).is_equal_approx(0.0, 0.05)

func test_at_home_rui_and_hex_watch_you_go_by_and_look_away_once_youre_gone() -> void:
	var home := _at_home()
	for id: String in Home.FIDGETS:
		var local := HarbourActor.new(home.locals[id])
		local.idle.fidget = {}
		home.walker.place(home.walk_map, RooftopPlan.STARTS_AT, 0.0)
		await local.run(1.0)
		await local.mark()
		_stand_by(home, local.figure, 0.7)
		await local.run(1.0)
		assert_float(local.turned("Head").y).override_failure_message(id).is_greater(0.4)
		_stand_by(home, local.figure, -0.7)
		await local.run(1.0)
		assert_float(local.turned("Head").y).override_failure_message(id).is_less(-0.4)
		home.walker.place(home.walk_map, RooftopPlan.STARTS_AT, 0.0)
		await local.run(1.0)
		assert_float(local.turned("Head").y).override_failure_message(id).is_equal_approx(0.0, 0.1)

func test_the_crowd_walks_on_more_than_one_stride() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var strides := {}
	for i in 40:
		strides[FigureKit.random_spec(rng, FigureKit.Pose.WALK, FigureKit.COATS[0], false).stride] = true
	assert_int(strides.size()).is_greater_equal(3)

func test_a_stride_changes_which_foot_leads() -> void:
	var left_leads := _emit_points({"pose": FigureKit.Pose.WALK, "stride": -1.0})
	var right_leads := _emit_points({"pose": FigureKit.Pose.WALK, "stride": 1.0})
	assert_bool(left_leads == right_leads).is_false()

func _emit_points(spec: Dictionary) -> PackedVector3Array:
	var m := ProcMesh.Merger.new()
	var g := ProcMesh.Merger.new()
	FigureKit.emit(m, g, FigureKit.glow_material(), Transform3D.IDENTITY, spec)
	var holder := Node3D.new()
	m.commit(holder, "Body")
	var points := PackedVector3Array()
	for mesh: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
		points.append_array(mesh.mesh.get_faces())
	holder.free()
	return points
