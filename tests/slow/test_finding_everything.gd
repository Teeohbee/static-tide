extends GameSuite
# How many nights it takes to find everything the neighbours lost and every sign

const GAMES := 400
const PASSES_ONE_BY := 0.25  # Not every patch on the way gets seen

func _nights_to_find_all(rng: RandomNumberGenerator) -> int:
	var found := {}
	for night in range(1, 100):
		var held := 0
		for it in NightDeal.deal(rng, HaulNight.THINGS, found, night == 1):
			if held == HaulNight.HOLD:
				break
			if night > 1 and rng.randf() < PASSES_ONE_BY:
				continue
			held += 1
			if it.has("id"):
				found[it.id] = Treasures.HOME
		if Treasures.unfound(found).is_empty():
			return night
	return 100

func test_everything_is_found_in_about_a_dozen_nights() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var nights: Array[int] = []
	for game in GAMES:
		nights.append(_nights_to_find_all(rng))
	nights.sort()
	var mean := float(nights.reduce(func(a: int, b: int) -> int: return a + b)) / GAMES
	print("Nights to find all twelve: mean %.1f, a quick tenth %d, a slow tenth %d" % [mean, nights[int(GAMES * 0.1)], nights[int(GAMES * 0.9)]])
	assert_float(mean).is_between(9.0, 13.0)
