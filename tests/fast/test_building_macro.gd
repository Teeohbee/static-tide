extends GdUnitTestSuite
# Buildings break their flat faces and level roofs with big shapes, from their own dice so the district's stay put

var _parent: Node3D

func before_test() -> void:
	_parent = Node3D.new()

func after_test() -> void:
	_parent.free()

func _highest(kit: DistrictKit) -> float:
	var top := -INF
	for mat: Material in kit.M._parts:
		for v: Vector3 in kit.M._parts[mat].v:
			top = maxf(top, v.y)
	return top

func test_the_district_spends_the_same_dice_with_the_macro_pass() -> void:
	var kit := DistrictKit.new(2077)
	kit.building(_parent, Transform3D.IDENTITY, 10.0, 20.0, 9.0, true)
	kit.kenney_building(_parent, Transform3D(Basis(), Vector3(20, 0, 0)), "building-a", 0.0)
	kit.building(_parent, Transform3D(Basis(), Vector3(-20, 0, 0)), 14.0, 15.0, 8.0, true, false)
	assert_int(kit.rng.state).is_equal(1415646350799460714)

func test_a_kenney_block_gets_clutter_on_its_roof() -> void:
	var kit := DistrictKit.new(2077)
	kit.kenney_building(_parent, Transform3D.IDENTITY, "building-a", 0.0)
	var roof := KenneyKit.bounds("city-commercial", "building-a").size.y * DistrictKit.K_SCALE
	assert_float(_highest(kit)).is_greater(roof + 0.5)

func test_the_same_spot_builds_the_same_building() -> void:
	var a := DistrictKit.new(1)
	var b := DistrictKit.new(99)
	var f := Transform3D(Basis(), Vector3(12, 0, -40))
	assert_int(a.macro_rng(f, 2.0).randi()).is_equal(b.macro_rng(f, 2.0).randi())
	assert_int(a.macro_rng(f, 2.0).randi()).is_not_equal(a.macro_rng(f, 9.0).randi())

func test_a_roof_step_with_a_negative_extent_still_faces_outward() -> void:
	var kit := DistrictKit.new(2077)
	kit.sharp_box(Transform3D.IDENTITY, Vector3(2, 3, -1), Vector3.ZERO, kit.concrete, Color.WHITE)
	var part: Dictionary = kit.M._parts[kit.concrete]
	var vertices: PackedVector3Array = part.v
	var indices: PackedInt32Array = part.i
	for i in range(0, indices.size(), 3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i + 1]]
		var c := vertices[indices[i + 2]]
		assert_float((c - a).cross(b - a).dot(a + b + c)).is_greater(0.0)

func test_kenney_cutouts_keep_the_imported_alpha_material() -> void:
	var model: Node3D = auto_free(KenneyKit.spawn("retro-urban", "tree-small"))
	var found_cutout := false
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(surface) as BaseMaterial3D
			if material != null and material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				found_cutout = true
				assert_object(part.get_active_material(surface)).is_same(material)
	assert_bool(found_cutout).is_true()

func test_kenney_two_sided_opaque_mesh_keeps_both_sides() -> void:
	var model: Node3D = auto_free(KenneyKit.spawn("watercraft", "boat-house-a"))
	var found_two_sided := false
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(surface) as BaseMaterial3D
			if source != null and source.cull_mode == BaseMaterial3D.CULL_DISABLED:
				found_two_sided = true
				var material := part.get_active_material(surface) as ShaderMaterial
				assert_object(material).is_not_null()
				assert_str(material.shader.code).contains("cull_disabled")
	assert_bool(found_two_sided).is_true()
