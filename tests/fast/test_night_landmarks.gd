extends GdUnitTestSuite
# The flood mast and the roof where people waited: what stops the tug is what you see, and only the all clear is lit

const HULL_REACHES := 2.0  # Metres up her side
const GIVE := 0.12
const STEP := 1.0 / 60.0
const LIGHTS := [WardPalette.Role.NEON, WardPalette.Role.LAMP, WardPalette.Role.LIT]

var _map := NightMap.new()
var _kit: NightKit

func before() -> void:
	_kit = NightKit.new(_map)
	_kit.build()

func _points(part_name: String) -> PackedVector3Array:
	var part: WardMesher.Part = _kit.parts[part_name]
	return part.frame * part.points

# Every edge drawn, cut down to what's level with her hull
func _beside_her(part_name: String) -> PackedVector3Array:
	var points := _points(part_name)
	var indices: PackedInt32Array = _kit.parts[part_name].indices
	var found := PackedVector3Array()
	for i in indices.size():
		var a := points[indices[i]]
		var b := points[indices[i + 1 if i % 3 < 2 else i - 2]]
		if maxf(a.y, b.y) < -NightMap.DRAUGHT or minf(a.y, b.y) > HULL_REACHES:
			continue
		for end: float in [-NightMap.DRAUGHT, HULL_REACHES]:
			found.append(a.lerp(b, clampf(inverse_lerp(a.y, b.y, end), 0.0, 1.0)) if absf(a.y - b.y) > 0.001 else a)
	return found

func _solids() -> Dictionary:
	return {"lantern": NightMap.footprint("flood_mast", NightMap.LANTERN, 0.0),
		"sight_machine": NightMap.footprint("machine", NightLandmarks.MACHINE, NightLandmarks.MACHINE_TURN)}

func test_what_she_can_touch_is_as_solid_as_it_looks() -> void:
	var solids := _solids()
	for part_name: String in solids:
		var solid: PackedVector2Array = solids[part_name]
		var reached := [INF, INF, INF, INF]
		for p in _beside_her(part_name):
			var at := Vector2(p.x, p.z)
			if NightMap.outside(solid, at) > GIVE:
				fail("%s sticks out %.2f m at %s" % [part_name, NightMap.outside(solid, at), p])
				return
			for i in 4:
				reached[i] = minf(reached[i], at.distance_to(solid[i]))
		for i in 4:
			assert_float(reached[i]).override_failure_message("%s is solid with nothing there, at %s" % [part_name, solid[i]]).is_less(0.25)
		assert_float(_map.clearance(NightMap.middle(solid))).is_less(0.0)

func test_the_mast_is_as_tall_as_ever_and_shows_only_the_all_clear() -> void:
	var tallest := -INF
	for p in _points("lantern"):
		tallest = maxf(tallest, p.y)
	assert_float(tallest).is_equal_approx(13.5, 0.1)
	assert_int(_lit("lantern")).is_equal(0)
	assert_int(_lit("lantern_lamp")).is_greater(0)

func _lit(part_name: String) -> int:
	var part: WardMesher.Part = _kit.parts[part_name]
	var count := 0
	for i in part.points.size():
		count += int(int(part.extra[i * 4]) in LIGHTS)
	return count

func test_run_into_them_from_any_side_she_can_back_off() -> void:
	for sight: Vector2 in [NightMap.LANTERN, NightLandmarks.MACHINE]:
		var tried := 0
		for turn in 12:
			var way := Vector2.from_angle(TAU * turn / 12.0)
			var start := sight - way * 10.0
			if _map.clearance(start) < BargeHull.RADIUS + 2.0:
				continue
			tried += 1
			assert_float(_backs_off(start, way)).override_failure_message("stuck on %s going %s" % [sight, way]).is_greater(0.5)
		assert_int(tried).is_greater(6)

# How far she goes in the last of five seconds astern, having leaned on it for a while
func _backs_off(start: Vector2, way: Vector2) -> float:
	var barge: Barge = auto_free(Barge.new())
	barge.hull_shape = NightHull.new(_map)
	add_child(barge)
	barge.bob_scale = 0.0
	barge.position = Vector3(start.x, 0, start.y)
	barge.heading = atan2(-way.x, -way.y)
	for frame in roundi(6.0 / STEP):
		barge.drive(0.0, 1.0, STEP)
	var before_last := Vector3.ZERO
	for frame in roundi(5.0 / STEP):
		if frame == roundi(4.0 / STEP):
			before_last = barge.position
		barge.drive(0.0, -1.0, STEP)
	return barge.position.distance_to(before_last)
