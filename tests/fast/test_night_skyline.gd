extends GdUnitTestSuite
# The adverts over the flooded ward: all shapes and sizes, and never all changing at once

func _adverts() -> Array[Dictionary]:
	var r := WardRng.new(7)
	return NightSkyline.adverts(r, NightSkyline.towers(r, -1000.0, 1400.0))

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
	var all := _adverts()
	for i in all.size():
		for k in i:
			if all[i].tower.row != all[k].tower.row:
				continue
			var gap: Vector2 = (all[i].size + all[k].size) / 2.0
			assert_bool(absf(all[i].at.x - all[k].at.x) > gap.x or absf(all[i].at.y - all[k].at.y) > gap.y).is_true()

func test_every_advert_hangs_on_its_tower() -> void:
	for it in _adverts():
		assert_float(it.at.y - it.size.y / 2.0).is_greater(WardCity.WALL_TOP)
		assert_float(it.at.y + it.size.y / 2.0).is_less(WardCity.WALL_TOP + it.tower.high)
		assert_float(it.at.x).is_equal_approx(it.tower.x, 0.01)
