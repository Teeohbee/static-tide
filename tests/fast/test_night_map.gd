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
