extends GdUnitTestSuite
# What lies under the tug is there to look at: it never touches her, and it's the same every night

const STEP := 1.0 / 60.0
const EVERY := 5  # Sunken roofs checked one by one

var _map: NightMap
var _cells: Dictionary
var _parts := {}  # Cell -> what is poured in it

func before() -> void:
	_map = NightMap.new()
	_cells = SunkenCity.cells(_map)
	for cell: Vector2i in _cells:
		_parts[cell] = SunkenCity.poured(_cells[cell]).parts.loose

# How deep a point of the sea has to be clear, for her to pass over it in a storm
static func _clear(p: Vector3) -> float:
	return NightMap.KEEL.x + NightMap.KEEL.y * NightSea.shelter(Vector2(p.x, p.z), 1.0) - SunkenCity.SPARE

func test_nothing_under_the_water_reaches_as_deep_as_she_goes() -> void:
	assert_int(_parts.size()).is_greater(50)
	for cell: Vector2i in _parts:
		var part: WardMesher.Part = _parts[cell]
		for i in part.points.size():
			var sway := part.extra[i * 4 + 3]
			var high := part.points[i].y + sway * sway * 0.03
			if high > -_clear(part.points[i]) + 0.001:
				fail("%s reaches %.2f, and she needs %.2f" % [cell, high, _clear(part.points[i])])
				return
	for building: Dictionary in _map.data.buildings:
		if building.top < 0.0:
			assert_float(-building.top).is_greater_equal(NightMap.clear_of_her(NightMap.shape_of(building.shape)) - 0.001)

func test_she_never_goes_deeper_than_what_is_kept_clear_in_a_storm() -> void:
	var tug: NightTug = auto_free(NightTug.new())
	tug.sea = NightSea.new()
	tug.sea.swell = NightOut.swell_in("storm")
	add_child(tug)
	tug.set_process(false)
	var under: Array[Vector3] = []
	for piece: MeshInstance3D in tug.hull.find_children("*", "MeshInstance3D", true, false):
		var on_the_hull := tug.hull.global_transform.affine_inverse() * piece.global_transform
		for p in piece.mesh.get_faces():
			if (on_the_hull * p).y < -0.6:
				under.append(on_the_hull * p)
	assert_array(under).is_not_empty()
	for start: Vector2 in [Vector2(-300, 90), Vector2(-520, 168), Vector2(10, 20)]:
		var spare := INF
		for way in 8:
			tug.position = Vector3(start.x, 0, start.y)
			tug.heading = way * TAU / 8.0
			for frame in 1500:
				tug.sea.time += STEP
				tug.sea.gusts.strength = 1.0
				tug.sea.gusts.middle = tug.at()
				tug.sea.gusts.way = Vector2.RIGHT.rotated(frame * 0.004)
				tug.drive(sin(frame * 0.01) * 0.3, 1.0, STEP)
				tug.position = Vector3(start.x, 0, start.y) + (tug.position - Vector3(start.x, 0, start.y)).limit_length(20.0)
				tug._process(STEP)
				if frame % 6 == 0:
					for p in under:
						var at := tug.hull.global_transform * p
						spare = minf(spare, _clear(at) + at.y)
		assert_float(spare).override_failure_message("By %s she has %.2f m to spare" % [start, spare]).is_between(0.0, 0.5)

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
	var again := SunkenCity.cells(NightMap.new())
	for cell: Vector2i in _parts:
		assert_bool(SunkenCity.poured(again[cell]).parts.loose.points == _parts[cell].points).is_true()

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

func test_no_street_lamp_stands_in_the_drowned_street_or_by_the_temple() -> void:
	for lamp: Array in JSON.parse_string(FileAccess.get_file_as_string(SunkenCity.LAMPS)):
		assert_float(NightMap.point(lamp).distance_to(DrownedStreet.MIDDLE)).is_greater(48.0)
		assert_float(NightMap.point(lamp).distance_to(NightLandmarks.TEMPLE)).is_greater(44.0)

func _as_shapes() -> Array:
	return _map.data.buildings.map(func(building: Dictionary) -> PackedVector2Array: return NightMap.shape_of(building.shape))

func test_at_sea_what_is_down_there_shows_near_her_and_never_in_the_mirror() -> void:
	var out := _out_at_sea()
	var pieces := _drawn(out)
	assert_int(pieces.size()).is_greater(1)
	assert_int(out.look._mirror_camera.cull_mask & SunkenCity.LAYER).is_equal(0)
	assert_int(out.rig.camera.cull_mask & SunkenCity.LAYER).is_not_equal(0)
	for piece: MeshInstance3D in pieces:
		assert_int(piece.layers).is_equal(SunkenCity.LAYER)
	assert_int(pieces.filter(func(it: MeshInstance3D) -> bool: return it.visibility_range_end == 0.0).size()).is_equal(1)
	assert_float(pieces.map(func(it: MeshInstance3D) -> float: return it.visibility_range_end).max()).is_equal(SunkenCity.SEEN_WITHIN)

func test_the_city_is_there_before_she_is_over_it() -> void:
	var out := _out_at_sea()
	_check_it_is_there(out)
	out.barge.position = Vector3(-470, 0, 200)
	await get_tree().process_frame
	await get_tree().process_frame
	_check_it_is_there(out)

func test_what_she_never_nears_is_never_built() -> void:
	var out := _out_at_sea()
	await get_tree().process_frame
	while (out.get_node("SunkenCity") as SunkenCells)._task >= 0:
		await get_tree().process_frame
	assert_int(_drawn(out).size()).is_less(roundi(_cells.size() * 0.3))

func test_a_night_that_ends_while_the_city_is_building_leaves_nothing_behind() -> void:
	var loose := _orphans()
	for ending: Callable in [
		func(out: NightOut) -> void: out.free(),
		func(out: NightOut) -> void: out.queue_free(),
		func(out: NightOut) -> void:
			remove_child(out)
			out.free(),
	]:
		var out := await _out_with_a_batch_waiting()
		assert_int(_orphans()).is_equal(loose)
		ending.call(out)
	await get_tree().process_frame
	assert_int(_orphans()).is_equal(loose)

func test_a_city_taken_out_of_the_tree_carries_on_when_it_is_put_back() -> void:
	var out: NightOut = auto_free(await _out_with_a_batch_waiting())
	var city: SunkenCells = out.get_node("SunkenCity")
	var batch := city._batch.duplicate()
	remove_child(out)
	add_child(out)
	while batch.any(func(cell: Vector2i) -> bool: return not city.has_node(SunkenCells.name_of(cell))):
		await get_tree().process_frame
	assert_int(batch.size()).is_greater(0)

func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

# Built on the thread, and not yet in the tree
func _out_with_a_batch_waiting() -> NightOut:
	var out: NightOut = (load(NightOut.SCENE) as PackedScene).instantiate()
	add_child(out)
	var city: SunkenCells = out.get_node("SunkenCity")
	while city._task < 0:
		await get_tree().process_frame
	while not WorkerThreadPool.is_task_completed(city._task):
		OS.delay_msec(1)
	return out

func _out_at_sea() -> NightOut:
	var out: NightOut = auto_free((load(NightOut.SCENE) as PackedScene).instantiate())
	add_child(out)
	return out

func _drawn(out: NightOut) -> Array:
	return out.get_node("SunkenCity").get_children()

func _check_it_is_there(out: NightOut) -> void:
	var at := Vector2(out.barge.position.x, out.barge.position.z)
	for cell: Vector2i in _cells:
		if SunkenCity.middle_of(cell).distance_to(at) < SunkenCells.NEAR:
			assert_bool(out.has_node("SunkenCity/" + SunkenCells.name_of(cell))).is_true()
