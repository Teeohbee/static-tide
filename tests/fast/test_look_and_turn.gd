extends GdUnitTestSuite
# The named cast turn to face you with the head leading and watch you while you're near; crowds sway and don't
# share one stride

const DT := 1.0 / 60.0

func _rui() -> Node3D:
	var rui: Node3D = auto_free(FigureKit.make(WardBuilder.RUI_SPEC))
	add_child(rui)
	FigureIdle.attach(rui, "")
	return rui

func _idle(figure: Node3D) -> FigureIdle:
	return figure.get_node("Idle")

func _run(seconds: float, figure: Node3D) -> void:
	for frame in roundi(seconds / DT):
		_idle(figure)._process(DT)

func _head_yaw(figure: Node3D) -> float:
	return (figure.get_meta("segments").head as Node3D).rotation.y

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
	var rui := _rui()
	rui.rotation.y = 0.0
	_idle(rui).face(PI * 0.5)
	_run(0.08, rui)
	var body := rui.rotation.y
	assert_float(body).is_greater(0.1)
	assert_float(body).is_less(PI * 0.5 - 0.3)
	assert_float(_head_yaw(rui)).is_greater(0.3)  # Already looking where the body is still turning
	_run(0.3, rui)
	assert_float(rui.rotation.y).is_equal_approx(PI * 0.5, 0.1)
	_run(1.0, rui)
	assert_float(_head_yaw(rui)).is_equal_approx(0.0, 0.05)

func test_facing_instantly_puts_the_body_straight_there() -> void:
	var rui := _rui()
	_idle(rui).face(1.0, true)
	assert_float(rui.rotation.y).is_equal(1.0)

func test_a_named_local_watches_you_walk_past_and_lets_you_go() -> void:
	var rui := _rui()
	rui.rotation.y = 0.0  # Facing -z
	_idle(rui).look_target = Vector3(-1.5, 1.6, -2.0)
	_run(1.0, rui)
	assert_float(_head_yaw(rui)).is_greater(0.4)
	_idle(rui).look_target = Vector3(1.5, 1.6, -2.0)
	_run(1.0, rui)
	assert_float(_head_yaw(rui)).is_less(-0.4)
	_idle(rui).look_target = Vector3(0, 1.6, 3.0)
	_run(1.0, rui)
	assert_float(_head_yaw(rui)).is_equal_approx(0.0, 0.05)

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

func test_merged_crowds_sway_and_the_named_cast_do_not() -> void:
	var kit := DistrictKit.new()
	kit.person(Vector3.ZERO, 0.0, FigureKit.COATS[0], false)
	var root: Node3D = auto_free(Node3D.new())
	kit.commit(root)
	var swaying := 0
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if DistrictKit.crowd_mesh(mesh):
			assert_float(mesh.get_instance_shader_parameter("sway")).is_equal(1.0)
			swaying += 1
	assert_int(swaying).is_greater(0)
	var rui := _rui()
	for body: GeometryInstance3D in rui.find_children("Body*", "GeometryInstance3D", true, false):
		assert_bool(body.get_instance_shader_parameter("sway") in [null, 0.0]).is_true()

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
