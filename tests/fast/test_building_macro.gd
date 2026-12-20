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
