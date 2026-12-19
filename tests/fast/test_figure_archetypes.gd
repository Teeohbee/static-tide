extends GdUnitTestSuite
# People come in builds: squat, tall, broad in a coat, hunched with age, kids and today's slim, with heads big
# enough to read on a handheld

func _emit(spec: Dictionary) -> Dictionary:
	var m := ProcMesh.Merger.new()
	var g := ProcMesh.Merger.new()
	FigureKit.emit(m, g, FigureKit.glow_material(), Transform3D.IDENTITY, spec)
	var points := PackedVector3Array()
	var tris := 0
	for merger: ProcMesh.Merger in [m, g]:
		for key: Material in merger._parts:
			points.append_array(merger._parts[key].v)
			tris += merger._parts[key].i.size() / 3
	return {"points": points, "tris": tris}

func _bounds(points: PackedVector3Array, above := -1.0) -> AABB:
	var box := AABB()
	var first := true
	for p in points:
		if p.y < above:
			continue
		if first:
			box = AABB(p, Vector3.ZERO)
			first = false
		else:
			box = box.expand(p)
	return box

func _body(archetype: String) -> AABB:
	return _bounds(_emit({"archetype": archetype, "hair_style": "bald"}).points)

func test_every_archetype_builds_within_the_triangle_budget() -> void:
	var rng := RandomNumberGenerator.new()
	for archetype: String in FigureKit.ARCHETYPES:
		for i in 20:
			rng.seed = i
			var spec := FigureKit.random_spec(rng, i % 7, FigureKit.COATS[0], i % 3 == 0)
			spec["archetype"] = archetype
			var built := _emit(spec)
			assert_int(built.tris).override_failure_message(archetype).is_between(200, FigureKit.TRIANGLE_BUDGET)

func test_the_builds_read_apart_in_silhouette() -> void:
	var slim := _body("slim")
	assert_float(_body("kid").size.y).is_less(slim.size.y * 0.75)
	assert_float(_body("tall").size.y).is_greater(slim.size.y * 1.05)
	assert_float(_body("squat").size.y).is_less(slim.size.y * 0.95)
	assert_float(_profile_depth("squat")).is_greater(_profile_depth("slim") * 1.2)
	assert_float(_body("broad_coat").size.x).is_greater(slim.size.x * 1.2)
	assert_float(_body("hunched_elder").size.y).is_less(slim.size.y * 0.97)

func test_heads_are_big_enough_to_read_on_a_handheld() -> void:
	var points: PackedVector3Array = _emit({"archetype": "slim", "hair_style": "bald"}).points
	var head := _bounds(points, 1.62)
	assert_float(head.size.x).is_greater_equal(0.19)  # 0.165 before G1

func test_the_named_cast_have_their_builds() -> void:
	assert_str(FisherFigure.SPEC.archetype).is_equal("broad_coat")
	assert_str(WardBuilder.RUI_SPEC.archetype).is_equal("squat")
	assert_str(WardBuilder.HEX_SPEC.archetype).is_equal("tall")

func test_the_crowd_draws_from_every_build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var seen := {}
	for i in 300:
		seen[FigureKit.random_spec(rng, FigureKit.Pose.STAND, FigureKit.COATS[0], false).archetype] = true
	assert_array(seen.keys()).contains_exactly_in_any_order(FigureKit.ARCHETYPES.keys())

func test_a_seated_build_keeps_its_hips_on_the_seat() -> void:
	var slim_hip := _hip_height({"archetype": "slim", "pose": FigureKit.Pose.SIT})
	for archetype: String in ["kid", "tall", "squat"]:
		assert_float(_hip_height({"archetype": archetype, "pose": FigureKit.Pose.SIT})).override_failure_message(archetype).is_equal_approx(slim_hip, 0.03)

func test_the_fisher_holds_the_rod_where_the_barge_mounts_it() -> void:
	var slim: PackedVector3Array = _emit({"pose": FigureKit.Pose.FISH, "hair_style": "bald"}).points
	var fisher: PackedVector3Array = _emit(FisherFigure.spec(FigureKit.Pose.FISH)).points
	assert_float(_furthest_right(fisher)).is_less(_furthest_right(slim) + 0.06)

# Front to back through the chest and belly, between the arms
func _profile_depth(archetype: String) -> float:
	var near := INF
	var far := -INF
	for p: Vector3 in _emit({"archetype": archetype, "hair_style": "bald"}).points:
		if absf(p.x) < 0.1 and p.y > 0.95 and p.y < 1.3:
			near = minf(near, p.z)
			far = maxf(far, p.z)
	return far - near

# Where a seated figure meets its seat: the underside of a thigh, halfway to the knee
func _hip_height(spec: Dictionary) -> float:
	spec["coat_len"] = 0.0
	spec["hair_style"] = "bald"
	var points: PackedVector3Array = _emit(spec).points
	var knee_z := 0.0
	for p in points:
		if p.x > 0.0:
			knee_z = minf(knee_z, p.z)
	var lowest := 9.0
	for p in points:
		if p.x > 0.0 and absf(p.z - knee_z * 0.45) < 0.03:
			lowest = minf(lowest, p.y)
	return lowest

func _furthest_right(points: PackedVector3Array) -> float:
	var x := -9.0
	for p in points:
		if p.y > 0.9 and p.y < 1.1 and p.z < -0.2:
			x = maxf(x, p.x)
	return x
