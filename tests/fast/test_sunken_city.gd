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
		for p: Vector3 in _kit.parts[part].points:
			if p.y >= keel:
				fail("%s reaches %.2f, and her keel comes down to %.2f" % [part, p.y, keel])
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
	for part: String in _under(_kit):
		assert_bool(again.parts[part].points == _kit.parts[part].points).is_true()
