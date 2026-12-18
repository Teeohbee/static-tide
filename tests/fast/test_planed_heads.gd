extends GdUnitTestSuite
# The planed head: one closed mesh of flat polygons, painted in skin tones, with nothing drawn on the face

const FLAT := 0.004
var _figures: Array[Node3D] = []

func after_test() -> void:
	for f in _figures:
		f.free()
	_figures.clear()

func _tris(spec: Dictionary) -> int:
	var m := ProcMesh.Merger.new()
	var g := ProcMesh.Merger.new()
	FigureKit.emit(m, g, FigureKit.glow_material(), Transform3D.IDENTITY, spec)
	var tris := 0
	for merger: ProcMesh.Merger in [m, g]:
		for key in merger._parts:
			tris += merger._parts[key].i.size() / 3
	return tris

func test_the_head_is_one_closed_mesh_every_edge_shared_by_two_polygons() -> void:
	var uses := {}
	for poly: Dictionary in FigureKit.head_polygons():
		var ids: PackedStringArray = poly.ids
		for i in ids.size():
			var pair := [ids[i], ids[(i + 1) % ids.size()]]
			pair.sort()
			var key := "%s|%s" % pair
			uses[key] = uses.get(key, 0) + 1
	assert_int(uses.size()).is_greater(100)
	for key in uses:
		assert_int(uses[key]).override_failure_message(key).is_equal(2)

func test_every_plane_is_flat_within_4_mm() -> void:
	for poly: Dictionary in FigureKit.head_polygons():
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
		assert_float(worst).override_failure_message(str(poly.ids)).is_less_equal(FLAT)

func test_every_plane_is_a_shade_of_skin() -> void:
	for poly: Dictionary in FigureKit.head_polygons():
		assert_float(poly.tone).override_failure_message(str(poly.ids)).is_between(0.6, 1.1)

func test_the_fisher_head_has_no_dark_paint_where_a_feature_would_be() -> void:
	var f := FigureKit.make(FisherFigure.spec(FigureKit.Pose.STAND))
	_figures.append(f)
	var head: Node3D = f.get_meta("segments").head
	for mi: MeshInstance3D in head.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			for c: Color in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_COLOR]:
				assert_float(maxf(c.r, maxf(c.g, c.b))).is_greater_equal(0.1)

func test_the_fisher_is_within_the_triangle_budget() -> void:
	assert_int(_tris(FisherFigure.spec(FigureKit.Pose.STAND))).is_less_equal(FigureKit.TRIANGLE_BUDGET)
