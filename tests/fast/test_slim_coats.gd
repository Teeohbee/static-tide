extends GdUnitTestSuite
# Coats are a narrow column with two lapel planes (ADR 0006): shoulders only a little wider than the hips

var _figures: Array[Node3D] = []

func after_test() -> void:
	for f in _figures:
		f.free()
	_figures.clear()

func _segment_box(spec: Dictionary, seg: String) -> AABB:
	var f := FigureKit.make(spec)
	_figures.append(f)
	var node: Node3D = f.get_meta("segments")[seg]
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", false, false):
		var b := mi.transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

func test_the_coat_is_a_slim_column() -> void:
	var torso := _segment_box({"archetype": "slim", "coat_len": 0.6}, "torso")
	var skirt := _segment_box({"archetype": "slim", "coat_len": 0.6}, "pelvis")
	assert_float(torso.size.x * 0.5).is_less_equal(0.235)
	assert_float(skirt.size.x * 0.5).is_less_equal(0.235)
	assert_float(torso.size.z).is_less_equal(0.3)

func test_a_broad_build_is_broader_but_still_close_cut() -> void:
	var slim := _segment_box({"archetype": "slim"}, "torso")
	var broad := _segment_box({"archetype": "broad_coat"}, "torso")
	assert_float(broad.size.x).is_greater(slim.size.x * 1.1)
	assert_float(broad.size.x * 0.5).is_less_equal(0.29)

func test_every_coat_has_two_lapel_planes_on_its_front() -> void:
	var coat := Color(0.4, 0.3, 0.2)
	var m := ProcMesh.Merger.new()
	FigureKit.emit(m, ProcMesh.Merger.new(), FigureKit.glow_material(), Transform3D.IDENTITY, {"coat": coat})
	var lapel_tris := 0
	for key: Material in m._parts:
		var part: Dictionary = m._parts[key]
		for i in range(0, part.i.size(), 3):
			var c: Color = part.c[part.i[i]]
			if c.is_equal_approx((coat * 0.8).srgb_to_linear()) and part.v[part.i[i]].z < -0.08:
				lapel_tris += 1
	assert_int(lapel_tris).is_equal(4)
