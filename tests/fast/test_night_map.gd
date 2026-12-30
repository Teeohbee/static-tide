extends GdUnitTestSuite
# Only what shows above the water stops the tug

var _map: NightMap
var _as_surveyed: Array

func before() -> void:
	_map = NightMap.new()
	_as_surveyed = JSON.parse_string(FileAccess.get_file_as_string(NightMap.MAP)).buildings

func _is_on(p: Vector2, shape: PackedVector2Array) -> bool:
	return Geometry2D.is_point_in_polygon(p, shape)

func test_a_sunken_roof_is_open_water_but_for_what_stands_on_it() -> void:
	var showing: Array[PackedVector2Array] = [NightMap.shape_of(_map.data.temple), NightMap.footprint("machine", NightLandmarks.MACHINE, NightLandmarks.MACHINE_TURN)]
	for kind: String in ["deck_shows", "deck_under", "jam", "slabs"]:
		for ring: Array in _map.data[kind]:
			showing.append(NightMap.shape_of(ring))
	for thing: Dictionary in _map.stands:
		showing.append(NightMap.footprint(thing.kind, thing.at, thing.turn))
	for building: Dictionary in _as_surveyed:
		if building.top > 0.0:
			showing.append(NightMap.shape_of(building.shape))
	var crossed := 0
	for building: Dictionary in _as_surveyed:
		var at := NightMap.point(building.shape[0]).lerp(NightMap.middle(NightMap.shape_of(building.shape)), 0.5)
		if building.top > 0.0 or not _is_on(at, _map.bounds) or showing.any(func(shape: PackedVector2Array) -> bool: return _is_on(at, shape)):
			continue
		crossed += 1
		assert_float(_map.clearance(at)).override_failure_message("Something unseen at %s, %.1f m down" % [at, -building.top]).is_greater(0.0)
	assert_int(crossed).is_greater(200)

func test_a_roof_that_shows_stops_her() -> void:
	for building: Dictionary in _as_surveyed:
		var at := NightMap.middle(NightMap.shape_of(building.shape))
		if building.top > 0.0 and _is_on(at, NightMap.shape_of(building.shape)):
			assert_float(_map.clearance(at)).is_less(0.0)

func test_what_stands_on_a_sunken_roof_stops_her() -> void:
	assert_array(_map.stands).is_not_empty()
	for thing: Dictionary in _map.stands:
		assert_float(_map.clearance(thing.at)).is_less(0.0)
	assert_float(_map.clearance(NightLandmarks.MACHINE)).is_less(0.0)

func test_no_roof_lies_where_the_swell_can_uncover_it() -> void:
	for building: Dictionary in _map.data.buildings:
		assert_bool(building.top <= -NightMap.DRAUGHT or building.top >= NightMap.FREEBOARD).is_true()

func _buildings() -> Array:
	return _as_surveyed.map(func(it: Dictionary) -> PackedVector2Array: return NightMap.shape_of(it.shape))

func test_the_streets_buildings_stand_clear_of_the_city_and_each_other() -> void:
	var stood := _buildings()
	for shape in DrownedStreet.footprints():
		for other: PackedVector2Array in stood:
			assert_array(Geometry2D.intersect_polygons(shape, other)).override_failure_message("%s overlaps %s" % [shape, other]).is_empty()
		assert_float(NightMap.outside(DrownedStreet.road(), NightMap.middle(shape))).is_greater(DrownedStreet.DEEP / 2.0 - 0.1)
		stood.append(shape)

func test_no_building_of_the_city_overlaps_another_by_the_street() -> void:
	var near := _buildings().filter(func(it: PackedVector2Array) -> bool: return NightMap.middle(it).distance_to(DrownedStreet.MIDDLE) < 90.0)
	for i in near.size():
		for j in i:
			assert_array(Geometry2D.intersect_polygons(near[i], near[j])).is_empty()

func test_the_street_is_a_stretch_of_a_road_that_runs_on_at_both_ends() -> void:
	for along: float in [DrownedStreet.REACH.x - 25.0, DrownedStreet.REACH.x, 0.0, DrownedStreet.REACH.y, DrownedStreet.REACH.y + 40.0]:
		var at := DrownedStreet.on_the_map(along, 0.0)
		for shape: PackedVector2Array in _buildings():
			if NightMap.middle(shape).distance_to(at) < 60.0:
				assert_float(NightMap.outside(shape, at)).override_failure_message("A building in the road at %s" % at).is_greater(6.0)

func test_every_shop_has_the_city_behind_or_beside_it() -> void:
	for shape in DrownedStreet.footprints():
		var nearest := INF
		for other: PackedVector2Array in _buildings():
			for corner in other:
				nearest = minf(nearest, NightMap.outside(shape, corner))
			for corner in shape:
				nearest = minf(nearest, NightMap.outside(other, corner))
		assert_float(nearest).is_less(8.0)

func test_the_shaders_have_the_street_where_it_stands() -> void:
	for path: String in ["res://night/night_picture.glsl", "res://night/night_lights.gdshaderinc"]:
		var code := FileAccess.get_file_as_string(path)
		for it: Array in [["STREET", DrownedStreet.MIDDLE]]:
			var found := RegEx.create_from_string("vec2 %s = vec2\\((.*?), (.*?)\\)" % it[0]).search(code)
			assert_float(Vector2(float(found.get_string(1)), float(found.get_string(2))).distance_to(it[1])).is_less(0.2)
		var lamps := RegEx.create_from_string("vec4\\((-?[\\d.]+), (-?[\\d.]+), (-?[\\d.]+), [\\d.]+\\)[,)]").search_all(code)
		var lit: Array = lamps.map(func(it: RegExMatch) -> Vector2: return Vector2(float(it.get_string(1)), float(it.get_string(3))))
		for ground: Array in [[DrownedStreet.MIDDLE, 30.0]]:
			assert_bool(lit.any(func(at: Vector2) -> bool: return at.distance_to(ground[0]) < ground[1])).is_true()
