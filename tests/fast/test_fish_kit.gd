extends GdUnitTestSuite
# Every fish has a shape in data/fish.json, and FishKit builds each one as a faceted mesh cheap enough for the
# catch lift, the jump and the tank.

const MAX_TRIANGLES := 400

func _triangles(node: Node) -> int:
	var count := 0
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (child as MeshInstance3D).mesh
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var indices: Variant = arrays[Mesh.ARRAY_INDEX]
			@warning_ignore("integer_division")
			count += (indices.size() if indices != null and indices.size() > 0 else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return count

func test_every_fish_has_a_valid_shape() -> void:
	for fish: Dictionary in FishDb.all():
		assert_array(FishKit.shape_errors(fish)).override_failure_message(fish.id).is_empty()

func test_a_broken_shape_is_caught() -> void:
	assert_array(FishKit.shape_errors({"id": "x", "shape": {"length": 0.3, "depth": 0.3, "tail": "lyre", "fins": "none", "glow": "none"}})).is_not_empty()
	assert_array(FishKit.shape_errors({"id": "x"})).is_not_empty()

func test_every_fish_builds_under_the_triangle_budget() -> void:
	for fish: Dictionary in FishDb.all():
		var model: Node3D = auto_free(FishKit.make(fish))
		var triangles := _triangles(model)
		assert_int(triangles).override_failure_message("%s: %d" % [fish.id, triangles]).is_greater(20)
		assert_int(triangles).override_failure_message("%s: %d" % [fish.id, triangles]).is_less(MAX_TRIANGLES)

func test_a_fish_is_as_long_as_its_shape_says_nose_forward() -> void:
	var fish := FishDb.get_fish("chrome_carp")
	var model: Node3D = auto_free(FishKit.make(fish))
	var bounds := AABB()
	for child in model.find_children("*", "MeshInstance3D", true, false):
		bounds = bounds.merge((child as MeshInstance3D).get_aabb()) if bounds.size != Vector3.ZERO else (child as MeshInstance3D).get_aabb()
	var length: float = fish.shape.length
	assert_float(bounds.size.x).is_between(length * 0.9, length * 1.4)
	assert_float(bounds.end.x).is_between(length * 0.4, length * 0.6)  # The nose is at +x

func test_glowing_fish_have_a_glow_part() -> void:
	var lantern: Node3D = auto_free(FishKit.make(FishDb.get_fish("smog_lantern")))
	assert_object(lantern.find_child("Glow*", true, false)).is_not_null()
	var carp: Node3D = auto_free(FishKit.make(FishDb.get_fish("chrome_carp")))
	assert_object(carp.find_child("Glow*", true, false)).is_null()
