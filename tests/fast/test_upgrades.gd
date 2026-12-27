extends GameSuite
# Gear, barge and cabin upgrades: the data, the shops' rows and what each upgrade changes.

func test_every_entry_is_well_formed() -> void:
	for entry: Dictionary in Upgrades.all():
		assert_bool(entry.shop in Upgrades.SHOPS).override_failure_message(entry.id).is_true()
		assert_bool(entry.kind in ["gear", "barge", "decor"]).override_failure_message(entry.id).is_true()
		assert_int(entry.tiers.size()).override_failure_message(entry.id).is_greater(0)
		var last := 0
		for tier: Dictionary in entry.tiers:
			assert_int(int(tier.cost)).override_failure_message(entry.id).is_greater(last)
			last = int(tier.cost)
			assert_str(tier.get("desc", "")).override_failure_message(entry.id).is_not_empty()
		if entry.kind != "decor":
			assert_bool(entry.has("base")).override_failure_message(entry.id).is_true()

func test_stats_step_up_with_each_tier() -> void:
	var levels := {}
	assert_float(Upgrades.stat(levels, "engine", "speed")).is_equal(Barge.MAX_SPEED)
	assert_int(Upgrades.cooler_slots(levels)).is_equal(10)
	assert_int(Upgrades.tank_slots(levels)).is_equal(0)
	assert_int(Upgrades.sonar(levels)).is_equal(0)
	levels = {"engine": 2, "cooler": 1, "tank": 3, "sonar": 1}
	assert_float(Upgrades.stat(levels, "engine", "speed")).is_greater(9.0)
	assert_int(Upgrades.cooler_slots(levels)).is_equal(16)
	assert_int(Upgrades.tank_slots(levels)).is_equal(8)
	assert_int(Upgrades.sonar(levels)).is_equal(1)

func test_a_better_rod_and_a_cosy_cabin_bring_bites_sooner() -> void:
	assert_float(Upgrades.wait_scale({})).is_equal(1.0)
	var rod := Upgrades.wait_scale({"rod": 1})
	assert_float(rod).is_less(1.0)
	var cosy := Upgrades.wait_scale({"rod": 1, "lanterns": 1, "hammock": 1})
	assert_float(cosy).is_less(rod)
	# Comfort helps only so much
	var everything := {}
	for entry: Dictionary in Upgrades.all():
		if entry.kind == "decor":
			everything[entry.id] = 1
	assert_float(Upgrades.wait_scale(everything)).is_equal_approx(Upgrades.COMFORT_FLOOR, 0.001)
	assert_float(Upgrades.bite_window({"rod": 2})).is_greater(Upgrades.bite_window({}))

func test_the_session_uses_the_rod_and_reel() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var plain := FishingSession.new(FishDb.get_fish("chrome_carp"), 1, rng)
	plain.power = 0.5
	plain.cast()
	rng.seed = 3
	var quick := FishingSession.new(FishDb.get_fish("chrome_carp"), 3, rng)
	quick.wait_scale = 0.5
	quick.power = 0.5
	quick.cast()
	assert_float(quick.wait_left).is_equal_approx(plain.wait_left * 0.5, 0.001)
	assert_float(quick.line_strength()).is_greater(plain.line_strength())
	assert_float(quick.reel_speed()).is_greater(plain.reel_speed())
	quick.bite_window = 2.0
	quick.update(10.0, false, false, 0, 0)  # The float lands
	quick.update(10.0, false, false, 0, 0)
	assert_float(quick.bite_left).is_equal(2.0)

func test_shops_list_what_is_left_to_buy() -> void:
	var rows := Upgrades.offers({}, "rui", 0)
	var ids := rows.map(func(r: Dictionary) -> String: return r.id)
	assert_array(ids).contains(["buy:reel", "buy:rod", "buy:cooler"])
	assert_bool(rows.all(func(r: Dictionary) -> bool: return not r.enabled)).is_true()  # Nothing affordable on 0 CR
	rows = Upgrades.offers({"reel": 2}, "rui", 10000)
	var reel: Dictionary = rows.filter(func(r: Dictionary) -> bool: return r.id.ends_with("reel"))[0]
	assert_str(reel.id).is_equal("owned:reel")
	assert_bool(reel.enabled).is_false()
	# Bought decor drops off the catalogue
	assert_int(Upgrades.offers({"radio": 1}, "catalogue", 10000).size()).is_equal(Upgrades.offers({}, "catalogue", 10000).size() - 1)

func test_buying_takes_credits_and_saves() -> void:
	GameState.credits = 500
	assert_bool(GameState.buy("rod")).is_true()
	assert_int(GameState.credits).is_equal(350)
	assert_bool(GameState.buy("hammock")).is_true()
	assert_bool(GameState.buy("hammock")).is_false()  # Only one hammock
	assert_bool(GameState.owns("hammock")).is_true()
	GameState.save()
	GameState.load_from_disk()
	assert_int(Upgrades.level(GameState.upgrades, "rod")).is_equal(1)
	assert_int(Upgrades.comfort(GameState.upgrades)).is_equal(3)

func test_home_has_its_own_upgrades_and_prices() -> void:
	var sold := func() -> Array: return Upgrades.offers({}, "hex", 0).map(func(row: Dictionary) -> String: return row.id)
	assert_array(sold.call()).not_contains(["buy:hold", "buy:haul_winch", "buy:lamp"])
	assert_int(Upgrades.cost({}, "engine")).is_equal(300)
	Parked.is_on = true
	var at_home: Array = sold.call()
	var engine := Upgrades.cost({}, "engine")
	var decor := Upgrades.offers({}, "catalogue", 0)
	Parked.is_on = false
	assert_array(at_home).is_equal(["buy:engine", "buy:hold", "buy:haul_winch", "buy:lamp"])
	assert_int(engine).is_equal(100)
	assert_bool(decor.any(func(row: Dictionary) -> bool: return "comfort" in row.desc)).is_false()
