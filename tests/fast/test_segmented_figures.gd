extends GdUnitTestSuite
# The named cast and the fisher are rigid segments pivoting at their joints, posed by FigurePose

var _figures: Array[Node3D] = []

func after_test() -> void:
	for f in _figures:
		f.free()
	_figures.clear()

func _make(spec: Dictionary) -> Node3D:
	var f := FigureKit.make(spec)
	_figures.append(f)
	return f

func _to_figure(node: Node3D, figure: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	while node != figure:
		xf = node.transform * xf
		node = node.get_parent()
	return xf

func _segmented_bounds(figure: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		var b := _to_figure(mi, figure) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

func _merged_bounds(spec: Dictionary) -> AABB:
	var m := ProcMesh.Merger.new()
	var g := ProcMesh.Merger.new()
	FigureKit.emit(m, g, FigureKit.glow_material(), Transform3D.IDENTITY, spec)
	var box := AABB()
	var first := true
	for merger: ProcMesh.Merger in [m, g]:
		for key: Material in merger._parts:
			for p: Vector3 in merger._parts[key].v:
				box = AABB(p, Vector3.ZERO) if first else box.expand(p)
				first = false
	return box

func _close(a: AABB, b: AABB, tolerance: float) -> bool:
	return a.position.distance_to(b.position) <= tolerance and a.end.distance_to(b.end) <= tolerance

func _world(figure: Node3D, seg: String) -> Vector3:
	return _to_figure(figure.find_child(seg, true, false), figure).origin

func test_a_figure_is_a_tree_of_segments() -> void:
	var f := _make({})
	for seg: String in FigureKit.SEGMENTS:
		var node: Node3D = f.find_child(seg, true, false)
		assert_object(node).override_failure_message(seg).is_not_null()
		var parent: String = FigureKit.SEGMENTS[seg]
		assert_str(str(node.get_parent().name)).override_failure_message(seg).is_equal(parent if parent != "" else "Figure")

func test_at_rest_a_segmented_figure_matches_the_merged_one() -> void:
	for pose: FigureKit.Pose in FigureKit.Pose.values():
		for archetype: String in ["slim", "squat", "hunched_elder", "kid"]:
			var spec := {"pose": pose, "archetype": archetype, "umbrella": 2 if pose == FigureKit.Pose.WALK else 0}
			var label := "%s %s" % [FigureKit.Pose.keys()[pose], archetype]
			assert_bool(_close(_segmented_bounds(_make(spec)), _merged_bounds(spec), 0.02)).override_failure_message(label).is_true()

func _vertex_keys(points: PackedVector3Array) -> Dictionary:
	var keys := {}
	for p in points:
		keys[Vector3i((p * 1000.0).round())] = true
	return keys

func _near(keys: Dictionary, k: Vector3i) -> bool:
	for x: int in [-1, 0, 1]:
		for y: int in [-1, 0, 1]:
			for z: int in [-1, 0, 1]:
				if keys.has(k + Vector3i(x, y, z)):
					return true
	return false

# Every surface of the merged figure is drawn by the segments too, so no joint cracks at rest
func test_at_rest_the_segments_draw_every_vertex_of_the_merged_figure() -> void:
	for pose: FigureKit.Pose in [FigureKit.Pose.SIT, FigureKit.Pose.ARMS_CROSSED, FigureKit.Pose.FISH, FigureKit.Pose.WALK]:
		var spec := {"pose": pose, "archetype": "hunched_elder"}
		var m := ProcMesh.Merger.new()
		var g := ProcMesh.Merger.new()
		FigureKit.emit(m, g, FigureKit.glow_material(), Transform3D.IDENTITY, spec)
		var merged := PackedVector3Array()
		for key: Material in m._parts:
			merged.append_array(m._parts[key].v)
		var f := _make(spec)
		var segmented := PackedVector3Array()
		for mi: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
			var xf := _to_figure(mi, f)
			for p: Vector3 in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				segmented.append(xf * p)
		var drawn := _vertex_keys(segmented)
		var missing := 0
		for k: Vector3i in _vertex_keys(merged):
			if not _near(drawn, k):
				missing += 1
		assert_int(missing).override_failure_message("%s: %d" % [FigureKit.Pose.keys()[pose], missing]).is_equal(0)

func test_the_named_cast_sit_on_their_joints() -> void:
	var f := _make(FisherFigure.spec(FigureKit.Pose.STAND))
	assert_float(_world(f, "shin_l").y).is_between(0.4, 0.6)
	assert_float(_world(f, "thigh_l").y).is_greater(_world(f, "shin_l").y)
	assert_float(_world(f, "upper_arm_r").y).is_greater(_world(f, "forearm_r").y)
	assert_float(_world(f, "upper_arm_r").x).is_greater(0.1)
	assert_float(_world(f, "head").y).is_greater(_world(f, "upper_arm_r").y - 0.1)

func test_turning_a_thigh_swings_the_shin_with_it() -> void:
	var f := _make({})
	var knee := _world(f, "shin_l")
	FigurePose.apply(f, {"thigh_l": Vector3(0.6, 0, 0)})
	var moved := _world(f, "shin_l")
	assert_float(moved.distance_to(knee)).is_greater(0.1)
	assert_float(moved.z).is_less(knee.z)  # Forward is -z
	FigurePose.apply(f, {})
	assert_vector(_world(f, "shin_l")).is_equal_approx(knee, Vector3.ONE * 0.0001)

func test_blend_hits_both_ends_and_moves_smoothly_between() -> void:
	var a := {"thigh_l": Vector3(-0.5, 0, 0), "head": Vector3(0, 0.3, 0)}
	var b := {"thigh_l": Vector3(0.4, 0, 0), "forearm_r": Vector3(-1.0, 0, 0)}
	assert_vector(FigurePose.blend(a, b, 0.0).thigh_l).is_equal_approx(a.thigh_l, Vector3.ONE * 0.0001)
	assert_vector(FigurePose.blend(a, b, 1.0).thigh_l).is_equal_approx(b.thigh_l, Vector3.ONE * 0.0001)
	assert_vector(FigurePose.blend(a, b, 1.0).head).is_equal_approx(Vector3.ZERO, Vector3.ONE * 0.0001)
	assert_vector(FigurePose.blend(a, b, 0.0).forearm_r).is_equal_approx(Vector3.ZERO, Vector3.ONE * 0.0001)
	var last := FigurePose.blend(a, b, 0.0)
	for i in range(1, 101):
		var now := FigurePose.blend(a, b, i / 100.0)
		for seg: String in now:
			assert_float((now[seg] - last[seg]).length()).override_failure_message(seg).is_less(0.03)
		last = now

func test_a_clip_hits_its_keys_and_is_continuous_round_the_loop() -> void:
	var clip := {"length": 1.0, "loop": true, "keys": [
		[0.0, {"thigh_l": Vector3(-0.4, 0, 0)}],
		[0.5, {"thigh_l": Vector3(0.4, 0, 0)}],
		[0.75, {"thigh_l": Vector3(0.1, 0, 0)}],
	]}
	for key: Array in clip["keys"]:
		assert_vector(FigurePose.sample(clip, key[0]).thigh_l).is_equal_approx(key[1].thigh_l, Vector3.ONE * 0.0001)
	var last: Vector3 = FigurePose.sample(clip, -0.5).thigh_l
	for i in range(1, 301):
		var now: Vector3 = FigurePose.sample(clip, -0.5 + i * 0.01).thigh_l
		assert_float((now - last).length()).is_less(0.04)
		last = now

func test_a_clip_that_does_not_loop_holds_its_ends() -> void:
	var clip := {"length": 1.0, "loop": false, "keys": [[0.2, {"head": Vector3(0, 0.2, 0)}], [0.8, {"head": Vector3(0, -0.2, 0)}]]}
	assert_vector(FigurePose.sample(clip, 0.0).head).is_equal_approx(Vector3(0, 0.2, 0), Vector3.ONE * 0.0001)
	assert_vector(FigurePose.sample(clip, 5.0).head).is_equal_approx(Vector3(0, -0.2, 0), Vector3.ONE * 0.0001)
