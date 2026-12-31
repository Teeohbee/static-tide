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
	var showing: Array[PackedVector2Array] = [_temple(), _gate(), _sign(), NightMap.footprint("machine", NightLandmarks.MACHINE, NightLandmarks.MACHINE_TURN)]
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

func test_she_never_stops_in_clear_air_by_the_tank_and_its_mast() -> void:
	var by_home := _map.stands.filter(func(it: Dictionary) -> bool: return it.at.distance_to(Vector2(-65, 23)) < 4.0)
	assert_array(by_home.map(func(it: Dictionary) -> String: return it.kind)).contains_exactly_in_any_order(["tank", "mast"])
	var drawn := by_home.map(func(it: Dictionary) -> PackedVector2Array: return NightMap.footprint(it.kind, it.at, it.turn))
	for x in range(-40, 41):
		for y in range(-40, 41):
			var at: Vector2 = Vector2(-65, 23) + Vector2(x, y) * 0.1
			var off := minf(NightMap.outside(drawn[0], at), NightMap.outside(drawn[1], at))
			if off > 0.55:
				assert_float(_map.clearance(at)).override_failure_message("Solid %.2f m off anything at %s" % [off, at]).is_greater(0.0)

func test_no_roof_lies_where_the_swell_can_uncover_it() -> void:
	for building: Dictionary in _map.data.buildings:
		assert_bool(building.top <= -NightMap.clear_of_her(NightMap.shape_of(building.shape)) or building.top >= NightMap.FREEBOARD).is_true()

func test_a_roof_deep_enough_already_is_where_it_was() -> void:
	for i in _as_surveyed.size():
		if _as_surveyed[i].top < -NightMap.UNMOVED:
			assert_float(_map.data.buildings[i].top).is_equal(_as_surveyed[i].top)
		elif _as_surveyed[i].top <= 0.0:
			assert_float(_map.data.buildings[i].top).is_between(-NightMap.UNMOVED - 0.001, _as_surveyed[i].top)

func _temple() -> PackedVector2Array:
	return NightMap.footprint("temple", NightLandmarks.TEMPLE, TempleTop.TURN)

func _gate() -> PackedVector2Array:
	return NightMap.footprint("gate", TempleTop.along(NightLandmarks.TEMPLE, TempleTop.GATE), TempleTop.TURN)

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

func test_the_temple_and_its_yard_stand_clear_of_the_city() -> void:
	for shape: PackedVector2Array in _buildings():
		for part: PackedVector2Array in [TempleTop.yard(NightLandmarks.TEMPLE), _temple(), _gate()]:
			assert_array(Geometry2D.intersect_polygons(shape, part)).is_empty()

func test_what_shows_of_the_temple_is_what_stops_her() -> void:
	var kit := WardKit.new()
	TempleTop.draw(kit, NightLandmarks.TEMPLE)
	var reach := {}
	for p: Vector3 in kit.parts.loose.points:
		if p.y < -NightMap.DRAUGHT or p.y > 3.5:
			continue
		var at := Vector2(p.x, p.z)
		var on_the_gate := at.distance_to(NightMap.middle(_gate())) < 9.0
		var shape := _gate() if on_the_gate else _temple()
		var out := NightMap.outside(shape, at)
		reach[on_the_gate] = maxf(reach.get(on_the_gate, -INF), out)
	for is_gate: bool in [true, false]:
		assert_float(reach[is_gate]).override_failure_message("%s: %.2f m" % ["Gate" if is_gate else "Tower", reach[is_gate]]).is_between(-0.3, 0.3)

func test_the_temple_and_its_gate_stop_her() -> void:
	assert_float(_map.clearance(NightLandmarks.TEMPLE)).is_less(0.0)
	assert_float(_map.clearance(TempleTop.along(NightLandmarks.TEMPLE, TempleTop.GATE))).is_less(0.0)

func test_she_can_sail_all_round_the_temple_and_between_its_tower_and_gate() -> void:
	for shape: PackedVector2Array in [_temple(), _gate()]:
		for corner in shape:
			var at := corner + (corner - NightMap.middle(shape)).normalized() * 4.0
			assert_float(_map.clearance(at)).is_greater(BargeHull.RADIUS)
	assert_float(_map.clearance(TempleTop.along(NightLandmarks.TEMPLE, 15.0))).is_greater(5.0)

func test_the_shaders_have_the_street_and_the_temple_where_they_stand() -> void:
	var yard := TempleTop.along(NightLandmarks.TEMPLE, TempleTop.YARD_MIDDLE)
	for path: String in ["res://night/night_picture.glsl", "res://night/night_lights.gdshaderinc"]:
		var code := FileAccess.get_file_as_string(path)
		for it: Array in [["STREET", DrownedStreet.MIDDLE], ["TEMPLE_YARD", yard], ["STREET_ENDS", DrownedStreet.MURK], ["YARD_ENDS", TempleTop.MURK]]:
			var found := RegEx.create_from_string("vec2 %s = vec2\\((.*?), (.*?)\\)" % it[0]).search(code)
			assert_float(Vector2(float(found.get_string(1)), float(found.get_string(2))).distance_to(it[1])).is_less(0.2)
		var lamps := RegEx.create_from_string("vec4\\((-?[\\d.]+), (-?[\\d.]+), (-?[\\d.]+), [\\d.]+\\)[,)]").search_all(code)
		var lit: Array = lamps.map(func(it: RegExMatch) -> Vector2: return Vector2(float(it.get_string(1)), float(it.get_string(3))))
		for ground: Array in [[DrownedStreet.MIDDLE, 30.0], [yard, 10.0], [NightLandmarks.TEMPLE, 9.0]]:
			assert_bool(lit.any(func(at: Vector2) -> bool: return at.distance_to(ground[0]) < ground[1])).is_true()

func _sign() -> PackedVector2Array:
	return NightMap.footprint("sign", DrownedStreet.on_the_map(DrownedStreet.SIGN.x, DrownedStreet.SIGN.y), DrownedStreet.TURN)

func test_the_cinemas_sign_stops_her() -> void:
	assert_float(_map.clearance(DrownedStreet.on_the_map(DrownedStreet.SIGN.x, DrownedStreet.SIGN.y))).is_less(0.0)

func test_nothing_of_the_street_or_the_temple_reaches_her_hull_but_what_stops_her() -> void:
	var kit := WardKit.new()
	DrownedStreet.draw(kit)
	TempleTop.draw(kit, NightLandmarks.TEMPLE)
	for p: Vector3 in kit.parts.loose.points:
		if p.y > SunkenCity.SPARE - NightMap.clear_of_her(PackedVector2Array([Vector2(p.x, p.z)])) and p.y < 3.5:
			var out := INF
			for solid: PackedVector2Array in [_temple(), _gate(), _sign()]:
				out = minf(out, NightMap.outside(solid, Vector2(p.x, p.z)))
			if out > 0.3:
				fail("Something %.1f m outside what stops her at %s" % [out, p])
				return
