extends GdUnitTestSuite
# The bite before the hook is set: what kind of fish has the bait, and how the water and the float show it.

const FRAME := 1.0 / 60.0

func _path(kind: String) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for frame in 66:  # The starter rod's bite window
		path.append(BiteSwirl.offset_for(kind, frame * FRAME))
	return path

func _lowest(path: Array[Vector3]) -> float:
	return path.map(func(at: Vector3) -> float: return at.y).min()

func test_every_fish_bites_as_light_heavy_or_rare_and_each_kind_has_some() -> void:
	var seen := {}
	for fish: Dictionary in FishDb.all():
		var kind := FishDb.bite_kind(fish)
		assert_bool(BiteSwirl.KINDS.has(kind)).override_failure_message("%s: %s" % [fish.id, kind]).is_true()
		seen[kind] = true
	assert_int(seen.size()).is_equal(BiteSwirl.KINDS.size())

func test_heavy_wins_over_rare_so_the_starter_reel_is_warned() -> void:
	assert_str(FishDb.bite_kind(FishDb.get_fish("old_halcyon"))).is_equal("heavy")
	assert_str(FishDb.bite_kind(FishDb.get_fish("ghost_koi"))).is_equal("rare")
	assert_str(FishDb.bite_kind(FishDb.get_fish("glowfin_minnow"))).is_equal("light")

func test_a_light_fish_tugs_the_float_up_and_down() -> void:
	var path := _path("light")
	var turns := 0
	for i in range(2, path.size()):
		turns += int(signf(path[i].y - path[i - 1].y) != signf(path[i - 1].y - path[i - 2].y))
	assert_int(turns).is_greater(4)

func test_a_heavy_fish_takes_the_float_under_and_keeps_it_there() -> void:
	var path := _path("heavy")
	assert_float(_lowest(path)).is_less(_lowest(_path("light")) - 0.2)
	assert_float(path[-1].y).is_equal_approx(_lowest(path), 0.01)
	assert_float(path[-1].z).is_greater(0.5)

func test_a_rare_fish_circles() -> void:
	var path := _path("rare")
	var across := path.map(func(at: Vector3) -> float: return at.x)
	assert_float(across.max()).is_greater(0.2)
	assert_float(across.min()).is_less(-0.2)

func test_the_swirl_opens_on_the_bite_and_fades_after_it() -> void:
	var swirl: BiteSwirl = auto_free(BiteSwirl.new())
	add_child(swirl)
	swirl.advance(FRAME)
	assert_bool(swirl.visible).is_false()
	swirl.open("heavy", Vector3(3, -1, 4))
	for frame in 15:
		swirl.advance(FRAME)
	assert_float(swirl.strength()).is_equal_approx(float(BiteSwirl.KINDS.heavy.strength), 0.001)
	assert_float(swirl.global_position.y).is_equal_approx(BiteSwirl.WATER_Y, 0.001)
	swirl.close()
	for frame in 60:
		swirl.advance(FRAME)
	assert_bool(swirl.visible).is_false()
