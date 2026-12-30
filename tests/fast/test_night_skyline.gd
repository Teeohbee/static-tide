extends GdUnitTestSuite
# The city over the flooded ward: no two towers the same side by side, and adverts of all shapes that never all change at once

const Shape := NightSkyline.Shape
const Light := NightSkyline.Light
const Size := NightSkyline.Size
const BAKED := "res://world_v2/parts/baked/%s.res"

func _towers() -> Array[Dictionary]:
	return NightSkyline.towers(WardRng.new("city_n".hash() % 1000), -1000.0, 1400.0)

func _adverts(is_west := false) -> Array[Dictionary]:
	var r := WardRng.new(("city_w" if is_west else "city_n").hash() % 1000)
	return NightSkyline.adverts(r, NightSkyline.towers(r, -560.0, 300.0, true) if is_west else NightSkyline.towers(r, -1000.0, 1400.0))

func _west() -> Array[Dictionary]:
	return NightSkyline.towers(WardRng.new("city_w".hash() % 1000), -560.0, 300.0, true)

# As the ward builds it, in the city's own places: along local x, facing local z
func _built(side: String) -> Array[WardMesher.Part]:
	var kit := NightKit.new(NightMap.new())
	kit.build()
	var found: Array[WardMesher.Part] = []
	for part: WardMesher.Part in kit.parts.values():
		if part.name.begins_with(side):
			found.append(part)
	assert_int(found.size()).is_greater(0)
	return found

func _between(from: float, to: float) -> Array[Dictionary]:
	return _towers().filter(func(it: Dictionary) -> bool: return it.x > from and it.x < to)

func _share(all: Array[Dictionary], lights: Array) -> float:
	return all.filter(func(it: Dictionary) -> bool: return it.light in lights).size() / float(all.size())

func _of(size: Size) -> Array[Dictionary]:
	return (_towers() + _west()).filter(func(it: Dictionary) -> bool: return it.size == size)

# --- Towers ---

func test_the_west_side_is_built_as_the_far_district() -> void:
	var lights := {}
	for part in _built("city_w"):
		for i in part.points.size():
			if int(part.extra[i * 4]) == WardCity.Role.CITY and part.extra[i * 4 + 2] >= 1.0:
				lights[int((part.extra[i * 4 + 2] - 1.0) * Light.size())] = true
	assert_array(lights.keys()).contains_exactly_in_any_order([Light.COLD, Light.CREAM, Light.DARK])

func test_neighbours_never_share_a_shape() -> void:
	for all: Array[Dictionary] in [_towers(), _west()]:
		for i in range(1, all.size()):
			if all[i].row == all[i - 1].row:
				assert_int(all[i].shape).is_not_equal(all[i - 1].shape)

func test_each_district_is_mostly_its_own_colour() -> void:
	var by_home := _between(-90.0, 1400.0)
	var middle := _between(-390.0, -180.0)
	var far_out := _between(-1000.0, -450.0) + _west()
	assert_float(_share(by_home, [Light.AMBER, Light.CREAM])).is_greater(0.75)
	assert_float(_share(middle, [Light.PINK])).is_greater(0.4)
	assert_float(_share(far_out, [Light.COLD, Light.DARK])).is_greater(0.65)
	assert_float(_share(by_home + far_out, [Light.PINK])).is_equal(0.0)

func test_the_city_is_low_by_home_and_tall_far_out() -> void:
	var high := func(sum: float, it: Dictionary) -> float: return sum + it.high
	var by_home := _between(-90.0, 1400.0)
	assert_float(by_home.reduce(high, 0.0) / by_home.size()).is_less(_west().reduce(high, 0.0) / _west().size() * 0.7)
	assert_bool(by_home.any(func(it: Dictionary) -> bool: return it.size == Size.GIANT)).is_false()

func test_there_are_wide_low_blocks_thin_towers_and_a_few_giants() -> void:
	assert_bool(_of(Size.LOW).all(func(it: Dictionary) -> bool: return it.wide >= 34.0 and it.high <= 65.0)).is_true()
	assert_bool(_of(Size.THIN).all(func(it: Dictionary) -> bool: return it.wide <= 12.0 and it.high >= 80.0)).is_true()
	assert_bool(_of(Size.GIANT).all(func(it: Dictionary) -> bool: return it.high >= 150.0)).is_true()
	assert_int(_of(Size.LOW).size()).is_greater(10)
	assert_int(_of(Size.THIN).size()).is_greater(20)
	assert_int(_of(Size.GIANT).size()).is_between(3, 8)

func test_giants_stop_short_of_the_top_of_the_screen() -> void:
	for it in _of(Size.GIANT):
		assert_float(it.high * NightSkyline.SPIRES.get(it.shape, 1.0)).is_less(195.0)

func test_the_lantern_has_a_low_and_unlit_piece_of_city_behind_it() -> void:
	var behind := _west().filter(func(it: Dictionary) -> bool: return it.x > -430.0 and it.x < -340.0)
	assert_int(behind.size()).is_greater(3)
	assert_bool(behind.any(func(it: Dictionary) -> bool: return it.size == Size.GIANT)).is_false()
	assert_float(_share(behind, [Light.COLD, Light.DARK])).is_equal(1.0)
	assert_bool(NightSkyline.adverts(WardRng.new(1), behind).is_empty()).is_true()

func test_the_lanterns_piece_of_city_is_built_dark() -> void:
	var towers := 0
	for part in _built("city_w"):
		for i in part.points.size():
			var p := part.points[i]
			if p.x < -420.0 or p.x > -350.0 or p.z > -20.0:
				continue
			var role := int(part.extra[i * 4])
			assert_bool(role in [WardCity.Role.AD, WardCity.Role.NEON]).is_false()
			if role == WardCity.Role.CITY and part.extra[i * 4 + 2] >= 1.0:
				towers += 1
				assert_array([Light.COLD, Light.DARK]).contains([int((part.extra[i * 4 + 2] - 1.0) * Light.size())])
				assert_float(p.y).is_less(130.0)
	assert_int(towers).is_greater(0)

func test_no_giant_is_dark() -> void:
	assert_bool(_of(Size.GIANT).any(func(it: Dictionary) -> bool: return it.light == Light.DARK)).is_false()

func test_giants_stand_apart_and_differ() -> void:
	for side: Array[Dictionary] in [_towers(), _west()]:
		var giants := side.filter(func(it: Dictionary) -> bool: return it.size == Size.GIANT)
		for i in range(1, giants.size()):
			assert_float(giants[i].x - giants[i - 1].x).is_greater(200.0)
			assert_int(giants[i].light).is_not_equal(giants[i - 1].light)
			assert_int(giants[i].shape).is_not_equal(giants[i - 1].shape)

func test_the_sky_shows_through_both_rows() -> void:
	var gaps := 0
	var clear_from := -1000.0
	var all := _towers()
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.x - a.wide / 2.0 < b.x - b.wide / 2.0)
	for it in all:
		if it.x - it.wide / 2.0 - clear_from >= NightSkyline.GAPS.x:
			gaps += 1
		clear_from = maxf(clear_from, it.x + it.wide / 2.0)
	assert_int(gaps).is_greater(6)

func test_no_tower_stands_in_the_next() -> void:
	var all := _towers()
	for i in range(1, all.size()):
		if all[i].row == all[i - 1].row:
			assert_float(all[i].x - all[i].wide / 2.0).is_greater(all[i - 1].x + all[i - 1].wide / 2.0)

func test_every_shape_is_used() -> void:
	var used := {}
	for it in _towers():
		used[it.shape] = true
	assert_int(used.size()).is_equal(Shape.size())

func test_an_arch_has_only_sky_behind_it() -> void:
	var all := _towers()
	var arches := all.filter(func(it: Dictionary) -> bool: return it.shape == Shape.ARCH)
	assert_int(arches.size()).is_greater(1)
	for arch: Dictionary in arches:
		for it in all:
			assert_bool(it == arch or absf(it.x - arch.x) >= (it.wide + arch.wide) / 2.0).is_true()

func test_an_arch_has_a_way_through_it() -> void:
	var kit := WardKit.new()
	NightSkyline.draw_tower(kit, WardRng.new(3), {"x": 0.0, "z": 0.0, "wide": 40.0, "high": 55.0, "shape": Shape.ARCH, "light": 0, "own": 0.3, "finish": 0})
	var part: WardMesher.Part = kit.parts.loose
	for up: float in [4.0, 15.0, 25.0]:
		for i in range(0, part.indices.size(), 3):
			var corners: Array[Vector2] = []
			for k in 3:
				var p := part.points[part.indices[i + k]]
				corners.append(Vector2(p.x, p.y))
			if Geometry2D.point_is_inside_triangle(Vector2(0.5, WardCity.WALL_TOP + up), corners[0], corners[1], corners[2]):
				fail("closed %d m up" % up)
				return

func test_every_tower_reaches_its_height_within_its_width() -> void:
	for shape: int in Shape.values():
		var kit := WardKit.new()
		NightSkyline.draw_tower(kit, WardRng.new(3), {"x": 0.0, "z": 0.0, "wide": 24.0, "high": 80.0, "shape": shape, "light": 0, "own": 0.3, "finish": 0})
		var bounds := AABB(Vector3.ZERO, Vector3.ZERO)
		for point: Vector3 in kit.parts.loose.points:
			bounds = bounds.expand(point)
		assert_float(bounds.end.y).is_greater(WardCity.WALL_TOP + 79.0)
		if shape > Shape.TWISTED:
			assert_float(bounds.size.x).is_less(26.0)

func test_every_light_is_used_and_few_are_dark() -> void:
	var count := {}
	for it in _towers():
		count[it.light] = count.get(it.light, 0) + 1
	assert_int(count.size()).is_equal(Light.size())
	assert_int(count[Light.DARK]).is_less(_towers().size() * 0.2)

func test_about_one_in_six_lights_up_in_its_own_way() -> void:
	var all := _towers()
	var finished := all.filter(func(it: Dictionary) -> bool: return it.finish != NightSkyline.Finish.WINDOWS)
	assert_float(finished.size() / float(all.size())).is_between(0.1, 0.22)
	for finish: int in NightSkyline.Finish.values():
		assert_bool(all.any(func(it: Dictionary) -> bool: return it.finish == finish)).is_true()

func test_a_crown_carries_its_towers_height() -> void:
	for high: float in [42.0, 140.0, 255.0]:
		var carried := NightSkyline.random_for({"high": high, "light": Light.PINK, "own": 0.5, "finish": NightSkyline.Finish.CROWN})
		var share := (fposmod((carried - 1.0) * Light.size(), 1.0) * 3.0 - 2.05) / 0.9
		assert_float(share * NightSkyline.HIGHEST).is_equal_approx(high, 0.01)

func test_no_advert_hides_a_crown() -> void:
	for it in _adverts():
		if it.tower.finish == NightSkyline.Finish.CROWN:
			assert_float(it.at.y + it.size.y / 2.0 - WardCity.WALL_TOP).is_less(it.tower.high * (1.0 - NightSkyline.CROWN))

func test_every_part_of_a_tower_carries_its_light() -> void:
	for shape: int in Shape.values():
		for light: int in Light.values():
			var kit := WardKit.new()
			NightSkyline.draw_tower(kit, WardRng.new(3), {"x": 0.0, "z": 0.0, "wide": 20.0, "high": 80.0, "shape": shape, "light": light, "own": 0.99, "finish": 0})
			var extra: PackedFloat32Array = kit.parts.loose.extra
			assert_int(extra.size()).is_greater(0)
			for i in range(0, extra.size(), 4):
				if int((extra[i + 2] - 1.0) * Light.size()) != light:
					fail("shape %d, light %d carries %f" % [shape, light, extra[i + 2]])
					return

func test_what_is_drawn_after_a_tower_doesnt_carry_its_light() -> void:
	var kit := WardKit.new()
	NightSkyline.draw_tower(kit, WardRng.new(3), {"x": 0.0, "z": 0.0, "wide": 20.0, "high": 80.0, "shape": Shape.STEPPED, "light": Light.PINK, "own": 0.5, "finish": 0})
	kit.box(Vector3.ZERO, Vector3.ONE, "city", WardCity.Role.CITY)
	assert_float(kit.last_random()).is_between(0.0, 0.999)

func test_homes_city_is_as_it_was_baked() -> void:
	_is_as_baked(WardCity.build, 1339484944, 986)
	_is_as_baked(WardCity.wheel, 77, 1210, "wheel")
	_is_as_baked(WardCity.tram, 77, 1300, "tram")
	_is_as_baked(WardCity.airship, 77, 1400, "airship")

func _is_as_baked(build: Callable, seed_value: int, first_id: int, whole := "") -> void:
	var kit := WardKit.new(seed_value)
	kit.next_id = first_id
	build.call(kit)
	for part: String in kit.parts:
		if not kit.parts[part].points.is_empty():
			var baked: ArrayMesh = load(BAKED % (whole if part == "loose" else part))
			assert_bool(kit.mesh_of(part).surface_get_arrays(0) == baked.surface_get_arrays(0)).override_failure_message(part + whole).is_true()

# --- Adverts ---

func test_adverts_come_in_all_shapes_and_sizes() -> void:
	var shapes := {}
	var areas: Array[float] = []
	for it in _adverts():
		shapes["wide" if it.size.x > it.size.y else "tall"] = true
		areas.append(it.size.x * it.size.y)
	assert_array(shapes.keys()).contains_exactly_in_any_order(["wide", "tall"])
	assert_float(areas.max()).is_greater(areas.min() * 10.0)

func test_neighbours_show_different_pictures_at_different_paces() -> void:
	var all := _adverts()
	for i in range(1, all.size()):
		assert_int(all[i].picture).is_not_equal(all[i - 1].picture)
		assert_float(absf(all[i].pace - all[i - 1].pace)).is_greater(0.1)

func test_both_rows_of_towers_have_some() -> void:
	var back := _adverts().filter(func(it: Dictionary) -> bool: return it.tower.row == NightSkyline.BACK)
	assert_int(back.size()).is_greater(8)
	assert_int(_adverts().size() - back.size()).is_greater(20)

func test_adverts_dont_overlap() -> void:
	_dont_overlap(_adverts())
	_dont_overlap(_adverts(true))

func _dont_overlap(all: Array[Dictionary]) -> void:
	for i in all.size():
		for k in i:
			if all[i].tower.row != all[k].tower.row:
				continue
			var gap: Vector2 = (all[i].size + all[k].size) / 2.0
			assert_bool(absf(all[i].at.x - all[k].at.x) > gap.x or absf(all[i].at.y - all[k].at.y) > gap.y).is_true()

func test_every_advert_fits_on_the_wall_behind_it() -> void:
	for it in _adverts() + _adverts(true):
		var bottom: float = it.at.y - it.size.y / 2.0 - WardCity.WALL_TOP
		assert_float(bottom).is_greater(0.0)
		assert_float(bottom + it.size.y).is_less(it.tower.high)
		assert_float(it.at.x).is_equal_approx(it.tower.x, 0.01)
		for up: float in [bottom, bottom + it.size.y]:
			assert_float(it.size.x).is_less(NightSkyline.wall(it.tower, up).x)

# --- Signs ---

func _signs(is_west := false) -> Array[Dictionary]:
	var r := WardRng.new(("city_w" if is_west else "city_n").hash() % 1000)
	var on := NightSkyline.towers(r, -560.0, 300.0, true) if is_west else NightSkyline.towers(r, -1000.0, 1400.0)
	return NightSkyline.signs(r, on, NightSkyline.adverts(r, on))

func test_every_sign_is_built_on_the_city() -> void:
	for side: String in ["city_n", "city_w"]:
		var neon := PackedVector3Array()
		for part in _built(side):
			for i in part.points.size():
				if int(part.extra[i * 4]) == WardCity.Role.NEON:
					neon.append(part.points[i])
		var all := _signs(side == "city_w")
		assert_int(all.size()).is_greater(1)
		for it in all:
			var bounds := AABB(it.at - Vector3(it.size.x, it.size.y, 4.0) / 2.0, Vector3(it.size.x, it.size.y, 4.0))
			assert_bool(Array(neon).any(func(p: Vector3) -> bool: return bounds.has_point(p))).override_failure_message("%s has no sign at %s" % [side, it.at]).is_true()

func test_only_a_failing_sign_has_failing_tubes() -> void:
	for kind: int in NightSkyline.Sign.values():
		for fails: bool in [false, true]:
			var kit := WardKit.new()
			NightSkyline.draw_sign(kit, {"at": Vector3.ZERO, "size": Vector2(4.4, 18.0), "kind": kind, "word": "KIVO", "paint": "nred", "fails": fails, "comes_on": 0.2})
			var extra: PackedFloat32Array = kit.parts.loose.extra
			var failing := false
			for i in range(0, extra.size(), 4):
				failing = failing or int(extra[i]) == WardCity.Role.NEON and extra[i + 2] > 0.79 and extra[i + 2] < 0.93
			assert_bool(failing).is_equal(fails)

func test_a_few_towers_have_signs_and_a_few_of_those_fail() -> void:
	var all := _signs()
	assert_int(all.size()).is_between(8, 25)
	assert_int(all.filter(func(it: Dictionary) -> bool: return it.fails).size()).is_between(1, floori(all.size() * 0.4))

func test_signs_are_red_or_amber_and_never_the_colour_of_their_tower() -> void:
	for it in _signs() + _signs(true):
		assert_array(["nred", "namber"]).contains([it.paint])
		assert_bool(it.tower.light == Light.AMBER and it.paint == "namber").is_false()

func test_every_sign_fits_on_the_wall_behind_it_and_clears_the_adverts() -> void:
	_fit_and_clear(_signs(), _adverts())
	_fit_and_clear(_signs(true), _adverts(true))

func _fit_and_clear(all: Array[Dictionary], hung: Array[Dictionary]) -> void:
	for it in all:
		var up: float = it.at.y - WardCity.WALL_TOP
		for end: float in [up - it.size.y / 2.0, up + it.size.y / 2.0]:
			assert_float(absf(it.at.x - it.tower.x) + it.size.x / 2.0).is_less(NightSkyline.wall(it.tower, end).x / 2.0)
		for advert in hung:
			var gap: Vector2 = (it.size + advert.size) / 2.0
			assert_bool(it.tower != advert.tower or absf(it.at.x - advert.at.x) > gap.x or absf(it.at.y - advert.at.y) > gap.y).is_true()

func test_every_word_can_be_drawn() -> void:
	for word: String in NightSkyline.WORDS:
		for letter in word:
			assert_bool(WardGlyphs.STROKES.has(letter)).override_failure_message(letter).is_true()

func test_signs_throw_no_light_into_homes_lamps() -> void:
	var kit := WardKit.new()
	for it in _signs():
		NightSkyline.draw_sign(kit, it)
	assert_int(kit.parts.loose.glows.size()).is_equal(0)
