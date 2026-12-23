extends GdUnitTestSuite
# The planed head: one closed mesh of flat polygons, painted in skin tones, with nothing drawn on the face

const FLAT := 0.004

func test_every_head_is_one_closed_mesh_every_edge_shared_by_two_polygons() -> void:
	for shape: String in FigureKit.HEAD_SHAPES:
		var uses := {}
		for poly: Dictionary in FigureKit.head_polygons(shape):
			var ids: PackedStringArray = poly.ids
			for i in ids.size():
				var pair := [ids[i], ids[(i + 1) % ids.size()]]
				pair.sort()
				var key := "%s|%s" % pair
				uses[key] = uses.get(key, 0) + 1
		assert_int(uses.size()).is_greater(100)
		for key: String in uses:
			assert_int(uses[key]).override_failure_message("%s %s" % [shape, key]).is_equal(2)

func test_every_plane_of_every_head_is_flat_within_4_mm() -> void:
	for shape: String in FigureKit.HEAD_SHAPES:
		_assert_flat(shape)

func test_no_two_heads_are_the_same_shape() -> void:
	var seen := {}
	for shape: String in FigureKit.HEAD_SHAPES:
		var key := str(FigureKit.head_polygons(shape).map(func(p: Dictionary) -> PackedVector3Array: return p.points))
		assert_bool(seen.has(key)).override_failure_message("%s is %s" % [shape, seen.get(key)]).is_false()
		seen[key] = shape

func test_the_crowd_wears_every_crowd_head_and_kids_wear_the_round_one() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var seen := {}
	for i in 200:
		var spec := FigureKit.random_spec(rng, FigureKit.Pose.STAND, FigureKit.COATS[0], false)
		seen[FigureKit.head_shape(spec)] = true
		if spec.archetype == "kid":
			assert_str(FigureKit.head_shape(spec)).is_equal("round")
	for shape: String in FigureKit.CROWD_HEADS:
		assert_bool(seen.has(shape)).override_failure_message(shape).is_true()

func _assert_flat(shape: String) -> void:
	for poly: Dictionary in FigureKit.head_polygons(shape):
		var pts: PackedVector3Array = poly.points
		var normal := Vector3.ZERO
		var centre := Vector3.ZERO
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			normal += Vector3((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y))
			centre += a
		normal = normal.normalized()
		centre /= pts.size()
		var worst := 0.0
		for p in pts:
			worst = maxf(worst, absf((p - centre).dot(normal)))
		assert_float(worst).override_failure_message("%s %s" % [shape, poly.ids]).is_less_equal(FLAT)

func test_every_plane_is_a_shade_of_skin() -> void:
	for poly: Dictionary in FigureKit.head_polygons():
		assert_float(poly.tone).override_failure_message(str(poly.ids)).is_between(0.6, 1.1)

func test_a_convex_hull_is_one_face_per_side_of_a_box() -> void:
	var box := []
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				box.append(Vector3(x, y, z))
	var faces := FigureKit.hull_faces(box)
	assert_int(faces.size()).is_equal(6)
	for face: Array in faces:
		assert_int(face[0].size()).is_equal(4)
		assert_float((face[1] as Vector3).length()).is_equal_approx(1.0, 0.0001)

func test_people_are_lit_as_the_mockup_is_and_the_fish_keep_their_bands() -> void:
	assert_bool(FigureKit.material().get_shader_parameter("planed") != false).is_true()
	assert_bool(FigureKit.banded_material().get_shader_parameter("planed")).is_false()
