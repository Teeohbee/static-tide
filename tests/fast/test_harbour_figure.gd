extends GdUnitTestSuite
# The harbour cast's skinned models, driven by the same poses and idle as the code-built figures

var figure: Node3D
var skeleton: Skeleton3D

func before_test() -> void:
	figure = auto_free(HarbourFigure.make("TrawlerBoss"))
	add_child(figure)
	skeleton = figure.find_children("*", "Skeleton3D", true, false)[0]
	for bone: String in ["LeftToe", "LeftFoot", "LeftUpperArm", "RightUpperArm", "RightHand", "Head"]:
		var attachment := BoneAttachment3D.new()
		attachment.name = "At" + bone
		skeleton.add_child(attachment)
		attachment.bone_name = bone
	await _settle()

# What hangs on a bone goes where the rig puts it; the skeleton itself only tells of the clip
func _held(bone: String) -> Transform3D:
	return figure.global_transform.affine_inverse() * (skeleton.get_node("At" + bone) as Node3D).global_transform

func _bone(bone: String) -> Vector3:
	return _held(bone).origin

func _settle() -> void:
	for i: int in 3:
		await get_tree().process_frame

func test_it_has_every_segment_the_poses_move() -> void:
	var segs: Dictionary = figure.get_meta("segments")
	assert_array(segs.keys()).contains(FigureKit.make(WardBuilder.RUI_SPEC).get_meta("segments").keys())
	assert_bool(segs.forearm_l.has_meta("tip")).is_true()
	assert_bool(segs.shin_r.has_meta("tip")).is_true()

func test_it_faces_the_way_the_other_figures_do() -> void:
	assert_float(_bone("LeftToe").z).is_less(_bone("LeftFoot").z)
	assert_float(_bone("LeftUpperArm").x).is_less(_bone("RightUpperArm").x)

func test_its_prints_survive_the_import() -> void:
	var body: MeshInstance3D = figure.find_children("*_Body", "MeshInstance3D", true, false)[0]
	var printed := 0
	for i: int in body.mesh.get_surface_count():
		var material := body.mesh.surface_get_material(i) as ShaderMaterial
		assert_object(material).is_not_null()
		if material.get_shader_parameter(&"fabric") != null:
			printed += 1
	assert_int(printed).is_greater(2)

func test_raising_an_arm_segment_raises_the_models_hand() -> void:
	await _settle()
	var was := _bone("RightHand")
	FigurePose.apply(figure, {"upper_arm_r": Vector3(1.3, 0, 0)})
	await _settle()
	var now := _bone("RightHand")
	assert_float(now.y).is_greater(was.y + 0.15)
	assert_float(now.z).is_less(was.z - 0.15)  # Forwards

func test_the_head_turns_the_way_the_segment_does() -> void:
	await _settle()
	var was := _held("Head").basis
	FigurePose.apply(figure, {"head": Vector3(0, 0.8, 0)})
	await _settle()
	var turned: float = (_held("Head").basis * was.inverse()).get_euler().y
	assert_float(turned).is_equal_approx(0.8, 0.12)

func test_leaning_carries_the_head_and_arms_with_it() -> void:
	await _settle()
	var was := _bone("Head")
	FigurePose.apply(figure, {"torso": Vector3(-0.3, 0, 0)})
	await _settle()
	assert_float(_bone("Head").z).is_less(was.z - 0.1)
	assert_float(_bone("LeftFoot").y).is_less(0.2)

func test_the_idle_runs_on_it() -> void:
	var idle := FigureIdle.attach(figure, "stir", 7)
	idle.gesture("point")
	for i: int in 30:
		idle._process(1.0 / 60.0)
	assert_float((figure.get_meta("segments").upper_arm_r as Node3D).rotation.x).is_greater(0.5)
