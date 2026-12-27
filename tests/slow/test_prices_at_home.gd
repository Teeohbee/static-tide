extends GameSuite
# What a simulated player can afford at Home, night by night, and whether the best winch leaves any challenge

const GAMES := 300
const LIFTS := 8  # Of each thing, for each winch
const PASSES_ONE_BY := 0.25
const GEAR := ["engine", "hold", "haul_winch", "lamp"]

var _keeps: Array[float] = []  # Mean condition with each winch
var _seconds: Array[float] = []
var _clean: Array[float] = []  # Share brought up without a mark

func before() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for tier in 3:
		var levels := {"haul_winch": tier}
		var total := Vector3.ZERO
		for record: Dictionary in SalvageThing.records():
			for i in LIFTS:
				var haul := SteerPlayer.play(SalvageThing.new(record, i % 2 == 0), SteerPlayer.Skill.AVERAGE, rng,
					Upgrades.stat(levels, "haul_winch", "lifts"), Upgrades.stat(levels, "haul_winch", "knocks"))
				total += Vector3(haul.condition, haul.seconds, float(haul.condition == 1.0))
		total /= SalvageThing.records().size() * LIFTS
		_keeps.append(total.x)
		_seconds.append(total.y)
		_clean.append(total.z)
		print("Winch %d: %.0f%% intact, %.1f s, %.0f%% unmarked" % [tier, total.x * 100.0, total.y, total.z * 100.0])

func before_test() -> void:
	super()
	Parked.is_on = true

func after_test() -> void:
	Parked.is_on = false
	super()

func test_a_better_winch_is_quicker_and_kinder_and_still_a_challenge() -> void:
	assert_float(_seconds[2]).is_less(_seconds[0] - 1.0)
	assert_float(_keeps[2]).is_greater(_keeps[0])
	assert_float(_clean[2]).is_less(0.85)

func _play(rng: RandomNumberGenerator) -> Dictionary:
	var levels := {}
	var found := {}
	var credits := 0
	var bought_on := 0
	var night := 0
	var all_found := 0
	while night < 60 and (_costs(levels).size() > 0 or all_found == 0):
		night += 1
		var room := int(Upgrades.stat(levels, "hold", "holds"))
		for it in NightDeal.deal(rng, HaulNight.THINGS, found, night == 1):
			if room == 0:
				break
			var is_seen := it.has("id") and Upgrades.stat(levels, "lamp", "tells") > 0.0
			if night > 1 and not is_seen and rng.randf() < PASSES_ONE_BY:
				continue
			room -= 1
			if it.has("id"):
				found[it.id] = Treasures.HOME
			else:
				credits += roundi(it.worth * _keeps[levels.get("haul_winch", 0)])
		if all_found == 0 and Treasures.unfound(found).is_empty():
			all_found = night
		var bought := false
		while _costs(levels).size() > 0:
			var cheapest: Array = _costs(levels)[0]
			if cheapest[0] > credits:
				break
			credits -= cheapest[0]
			levels[cheapest[1]] = levels.get(cheapest[1], 0) + 1
			bought = true
		if bought:
			bought_on += 1
	return {"nights": night, "bought_on": bought_on, "all_found": all_found}

# What's left to buy from Hex and the catalogue, cheapest first
func _costs(levels: Dictionary) -> Array:
	var costs := []
	for entry: Dictionary in Upgrades.all():
		if (entry.id in GEAR or entry.kind == "decor") and not Upgrades.is_maxed(levels, entry.id):
			costs.append([Upgrades.cost(levels, entry.id), entry.id])
	costs.sort()
	return costs

func test_something_to_buy_most_nights_and_everything_by_about_the_eleventh() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var nights := 0.0
	var share := 0.0
	var found := 0.0
	for game in GAMES:
		var played := _play(rng)
		nights += float(played.nights) / GAMES
		share += float(played.bought_on) / played.nights / GAMES
		found += float(played.all_found) / GAMES
	print("Everything bought and found by night %.1f, bought something on %.0f%% of nights, all found by night %.1f" % [nights, share * 100.0, found])
	assert_float(share).is_greater(0.75)
	assert_float(nights).is_between(9.0, 13.0)

func test_hexs_eight_tiers_come_to_about_a_thousand_and_the_decor_to_three_hundred() -> void:
	var gear := 0
	var decor := 0
	for entry: Dictionary in Upgrades.all():
		for tier: Dictionary in entry.tiers:
			if entry.id in GEAR:
				assert_int(Upgrades.price(tier)).is_between(60, 200)
				gear += Upgrades.price(tier)
			elif entry.kind == "decor":
				decor += Upgrades.price(tier)
	assert_int(gear).is_between(950, 1050)
	assert_int(decor).is_between(270, 330)
