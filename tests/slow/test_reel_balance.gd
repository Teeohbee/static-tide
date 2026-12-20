extends GdUnitTestSuite
# The look and feel plan's D3 targets for the fight, played by ReelPlayer's simulated players, 200 fights a case
# with seeded dice. Slow: run with tests/run.sh slow (and tools/reel_balance.gd prints the detail).

const FIGHTS := 200

func _mean_rate(fishes: Array, tier: int, profile: ReelPlayer.Profile, easy := false) -> float:
	var total := 0.0
	for fish: Dictionary in fishes:
		total += ReelPlayer.land_rate(fish, tier, profile, FIGHTS, easy).x
	return total / fishes.size()

func _ordinary() -> Array:
	return FishDb.all().filter(func(fish: Dictionary) -> bool: return not fish.get("heavy", false))

func _heavy() -> Array:
	return FishDb.all().filter(func(fish: Dictionary) -> bool: return fish.get("heavy", false))

func test_a_careless_player_lands_most_ordinary_fish_on_the_starter_reel() -> void:
	assert_float(_mean_rate(_ordinary(), 1, ReelPlayer.Profile.CARELESS)).is_between(0.7, 0.85)

func test_a_skilled_player_lands_nearly_every_ordinary_fish_on_the_starter_reel() -> void:
	for fish: Dictionary in _ordinary():
		assert_float(ReelPlayer.land_rate(fish, 1, ReelPlayer.Profile.SKILLED, FIGHTS).x) \
			.override_failure_message(fish.id).is_greater_equal(0.95)

func test_heavy_fish_on_the_starter_reel_are_a_long_shot_even_for_a_skilled_player() -> void:
	assert_float(_mean_rate(_heavy(), 1, ReelPlayer.Profile.SKILLED)).is_between(0.15, 0.25)

func test_the_carbon_reel_makes_heavy_fish_landable() -> void:
	for fish: Dictionary in _heavy():
		assert_float(ReelPlayer.land_rate(fish, 2, ReelPlayer.Profile.SKILLED, FIGHTS).x) \
			.override_failure_message(fish.id).is_greater_equal(0.8)

func test_easy_reel_lands_everything_for_a_careless_player() -> void:
	assert_float(_mean_rate(_ordinary(), 1, ReelPlayer.Profile.CARELESS, true)).is_equal(1.0)
