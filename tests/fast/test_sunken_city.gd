extends GdUnitTestSuite
# What lies under the tug is there to look at: it never touches her, and it's the same every night

const EVERY := 5  # Sunken roofs checked one by one

var _map: NightMap
var _kit: NightKit

func before() -> void:
	_map = NightMap.new()
	_kit = NightKit.new(_map)
	_kit.build()

func _under(kit: NightKit) -> Array:
	return kit.parts.keys().filter(func(part: String) -> bool: return part.begins_with("under") or part == "seabed")

func _keel() -> float:
	var tug: HaulTug = auto_free(HaulTug.new())
	add_child(tug)
	var lowest := INF
	for piece: MeshInstance3D in tug.find_children("*", "MeshInstance3D", true, false):
		lowest = minf(lowest, (piece.global_transform * piece.get_aabb()).position.y)
	return lowest

func test_nothing_added_reaches_her_hull_even_in_a_trough() -> void:
	var trough := 0.0
	var sea := NightSea.new()
	sea.swell = NightSea.LIGHT
	for i in 400:
		sea.time = i * 0.5
		trough = minf(trough, sea.height(Vector2(-300.0 + i, 60.0)))
	var keel := _keel() + trough
	assert_int(_under(_kit).size()).is_greater(50)
	for part: String in _under(_kit):
		for i: int in _kit.parts[part].points.size():
			var sway: float = _kit.parts[part].extra[i * 4 + 3]
			var high: float = _kit.parts[part].points[i].y + sway * sway * 0.03
			if high >= keel:
				fail("%s reaches %.2f, and her keel comes down to %.2f" % [part, high, keel])
				return

func test_what_is_on_a_roof_stays_on_it() -> void:
	for i in range(0, _map.data.buildings.size(), EVERY):
		var building: Dictionary = _map.data.buildings[i]
		if building.top >= 0.0 or building.top < NightKit.SEEN_DOWN_TO:
			continue
		var shape := NightMap.shape_of(building.shape)
		var kit := WardKit.new()
		SunkenCity.roof(kit, shape, building.top)
		for p: Vector3 in kit.parts.loose.points:
			if NightMap.outside(shape, Vector2(p.x, p.z)) > 0.4:
				fail("Something %.1f m off the roof at %s" % [NightMap.outside(shape, Vector2(p.x, p.z)), NightMap.middle(shape)])
				return

func test_every_night_finds_it_as_it_was() -> void:
	var again := NightKit.new(NightMap.new())
	again.build()
	for part: String in _kit.parts:
		assert_bool(again.parts[part].points == _kit.parts[part].points).is_true()

func test_some_roofs_have_fallen_in_and_most_have_not() -> void:
	var sunk: Array = _map.data.buildings.filter(func(it: Dictionary) -> bool: return it.top < 0.0 and it.top > NightKit.SEEN_DOWN_TO)
	var fallen: Array = sunk.filter(func(it: Dictionary) -> bool: return not SunkenCity.fallen_in(NightMap.shape_of(it.shape), it.top).is_empty())
	assert_float(float(fallen.size()) / sunk.size()).is_between(0.05, 0.4)

func test_a_fallen_roof_is_open_and_the_rest_of_it_is_whole() -> void:
	for building: Dictionary in _map.data.buildings:
		var shape := NightMap.shape_of(building.shape)
		var hole := SunkenCity.fallen_in(shape, building.top) if building.top < 0.0 else PackedVector2Array()
		var left := 0.0
		for piece: PackedVector2Array in SunkenCity.with_hole(shape, hole):
			left += _area(piece)
			assert_bool(not hole.is_empty() and Geometry2D.is_point_in_polygon(NightMap.middle(hole), piece)).is_false()
		assert_float(left).is_equal_approx(_area(shape) - _area(hole), 0.1)

func test_nothing_stands_over_a_hole() -> void:
	for building: Dictionary in _map.data.buildings:
		if building.top >= 0.0:
			continue
		var hole := SunkenCity.fallen_in(NightMap.shape_of(building.shape), building.top)
		if not hole.is_empty():
			for thing: Dictionary in _map.stands:
				assert_bool(Geometry2D.is_point_in_polygon(thing.at, hole)).is_false()

func test_kelp_grows_on_most_roofs_with_room_for_it() -> void:
	var grown := 0
	var roofs := 0
	for building: Dictionary in _map.data.buildings:
		var shape := NightMap.shape_of(building.shape)
		if building.top < -5.0 and building.top > NightKit.SEEN_DOWN_TO and _area(shape) > 150.0 and NightMap.outside(shape, DrownedStreet.MIDDLE) > 80.0:
			roofs += 1
			grown += int(_leaves_on(shape, building.top).any(func(p: Vector3) -> bool: return p.y > building.top + 1.0))
	assert_float(float(grown) / roofs).is_greater(0.6)

func test_nothing_grows_or_falls_by_the_drowned_street() -> void:
	for corner: Vector2 in [Vector2(30, 0), Vector2(-8, 45), Vector2(-50, -30)]:
		var shape := _block_at(DrownedStreet.MIDDLE + corner, Vector2(16, 16))
		assert_array(_leaves_on(shape, -8.0)).is_empty()
		assert_array(SunkenCity.fallen_in(shape, -8.0)).is_empty()

func test_a_long_roof_that_passes_the_street_has_nothing_on_it_though_its_corners_are_far_off() -> void:
	assert_array(_leaves_on(_block_at(DrownedStreet.MIDDLE + Vector2(-100, 30), Vector2(200, 16)), -8.0)).is_empty()

func _block_at(corner: Vector2, size: Vector2) -> PackedVector2Array:
	return PackedVector2Array([corner, corner + Vector2(size.x, 0), corner + size, corner + Vector2(0, size.y)])

func _leaves_on(shape: PackedVector2Array, top: float) -> Array:
	var kit := WardKit.new()
	SunkenCity.roof(kit, shape, top)
	var part: WardMesher.Part = kit.parts.loose
	return range(part.points.size()).filter(func(i: int) -> bool: return int(part.extra[i * 4]) == WardPalette.Role.LEAF).map(func(i: int) -> Vector3: return part.points[i])

func _area(shape: PackedVector2Array) -> float:
	var twice := 0.0
	for i in shape.size():
		twice += shape[i].cross(shape[(i + 1) % shape.size()])
	return absf(twice) / 2.0

func test_the_street_lamps_stand_clear_of_the_buildings() -> void:
	var lamps: Array = JSON.parse_string(FileAccess.get_file_as_string(SunkenCity.LAMPS))
	assert_int(lamps.size()).is_greater(200)
	var shapes := _as_shapes()
	for lamp: Array in lamps:
		var at := NightMap.point(lamp)
		for shape: PackedVector2Array in shapes:
			if at.distance_to(shape[0]) < 60.0 and NightMap.outside(shape, at) < 1.0:
				fail("A lamp in the wall at %s" % at)
				return

func _as_shapes() -> Array:
	return _map.data.buildings.map(func(building: Dictionary) -> PackedVector2Array: return NightMap.shape_of(building.shape))

func test_only_what_is_near_her_is_drawn_and_none_of_it_in_the_mirror() -> void:
	for piece in _kit.to_pieces(null):
		auto_free(piece)
		SunkenCity.settle(piece)
		if piece.name.begins_with("under"):
			assert_float(piece.visibility_range_end).is_greater(0.0)
			assert_int(piece.layers).is_equal(SunkenCity.LAYER)
		elif piece.name != "seabed":
			assert_int(piece.layers).is_equal(1)
