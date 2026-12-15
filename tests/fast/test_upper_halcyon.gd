extends GameSuite
# Upper Halcyon reads as a city with depth and one shape you'd know, and costs the Deck no lights

var ward: Ward

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)

func _city() -> Node3D:
	return ward.find_child("UpperHalcyon", true, false)

func test_the_towers_stand_in_three_depth_layers() -> void:
	var bands := {}
	for tower in OuterWard.skyline_towers(RandomNumberGenerator.new()):
		bands[OuterWard.skyline_layer(tower[0].x)] = true
	assert_array(bands.keys()).contains_exactly_in_any_order([0, 1, 2])

func test_it_has_one_landmark_the_story_can_point_at() -> void:
	var tower := ward.find_child("SunLampTower", true, false) as Node3D
	assert_object(tower).is_not_null()
	assert_float(tower.global_position.x).is_greater(300.0)

func test_it_has_a_searchlight_and_billboards() -> void:
	assert_object(ward.find_child("Searchlight", true, false)).is_not_null()
	var boards := ward.find_children("*", "AdvertScreen", true, false).filter(func(s): return s.global_position.x > 300.0)
	assert_int(boards.size()).is_between(1, 2)

func test_it_adds_no_lights() -> void:
	assert_int(_city().find_children("*", "Light3D", true, false).size()).is_equal(0)
	assert_int(ward.find_child("SunLampTower", true, false).find_children("*", "Light3D", true, false).size()).is_equal(0)

func test_nothing_stands_between_the_water_and_the_sun_lamp() -> void:
	for tower in OuterWard.skyline_towers(RandomNumberGenerator.new()):
		var front: bool = tower[0].x < OuterWard.SUN_LAMP.x and absf(tower[0].z - OuterWard.SUN_LAMP.z) < OuterWard.SUN_LAMP_GAP
		assert_bool(front).override_failure_message(str(tower[0])).is_false()
