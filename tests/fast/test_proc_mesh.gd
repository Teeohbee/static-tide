extends GdUnitTestSuite

func _faces_outward(mesh: ArrayMesh) -> bool:
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in range(0, vertices.size(), 3):
		var front := (vertices[i + 2] - vertices[i]).cross(vertices[i + 1] - vertices[i])
		if front.dot(normals[i] + normals[i + 1] + normals[i + 2]) <= 0.0:
			return false
	return true

func _boundary_edges(mesh: ArrayMesh) -> int:
	var edges: Dictionary = {}
	var faces := mesh.get_faces()
	for i in range(0, faces.size(), 3):
		for j in 3:
			var a := faces[i + j].snapped(Vector3.ONE * 0.00001)
			var b := faces[i + (j + 1) % 3].snapped(Vector3.ONE * 0.00001)
			var key := [a, b] if a < b else [b, a]
			edges[key] = int(edges.get(key, 0)) + 1
	var boundaries := 0
	for count: int in edges.values():
		if count != 2:
			boundaries += 1
	return boundaries

func test_rounded_box_faces_forward_across_its_uv_seams() -> void:
	var mesh := ProcMesh.rounded_box(Vector3(2, 3, 4))
	assert_bool(_faces_outward(mesh)).is_true()
	assert_int(_boundary_edges(mesh)).is_equal(0)

func test_straight_tube_faces_outward_with_closed_ends() -> void:
	var mesh := ProcMesh.tube(PackedVector3Array([Vector3.ZERO, Vector3.BACK]), 0.2)
	assert_bool(_faces_outward(mesh)).is_true()
	assert_int(_boundary_edges(mesh)).is_equal(0)

func test_closed_tube_shares_one_ring_at_the_join() -> void:
	var points := PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.RIGHT + Vector3.BACK, Vector3.BACK, Vector3.ZERO])
	var mesh := ProcMesh.tube(points, 0.05)
	assert_bool(_faces_outward(mesh)).is_true()
	assert_int(_boundary_edges(mesh)).is_equal(0)

func test_hull_faces_outward_and_is_closed_below_the_gunwale() -> void:
	var mesh := ProcMesh.hull(5.4, 2.3, 0.9)
	var faces := mesh.get_faces()
	var side := faces[0] + faces[1] + faces[2]
	var front := (faces[2] - faces[0]).cross(faces[1] - faces[0])
	assert_float(front.dot(Vector3(side.x, -1.0, 0))).is_greater(0.0)
	assert_int(_boundary_edges(mesh)).is_equal(30)

func test_umbrella_has_one_closed_canopy_with_two_colours() -> void:
	var mesh := BargeDressing.umbrella_canopy()
	assert_bool(_faces_outward(mesh)).is_true()
	assert_int(_boundary_edges(mesh)).is_equal(0)
	assert_float(mesh.get_aabb().size.x).is_equal_approx(1.2, 0.00001)
	assert_float(mesh.get_aabb().size.z).is_equal_approx(1.2, 0.00001)
