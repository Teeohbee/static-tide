extends GameSuite
# Tug and cabin upgrades: the data, the shops' rows and what each upgrade changes.

func test_every_entry_is_well_formed() -> void:
	for entry: Dictionary in Upgrades.all():
		assert_bool(entry.shop in Upgrades.SHOPS).override_failure_message(entry.id).is_true()
		assert_bool(entry.kind in ["barge", "decor"]).override_failure_message(entry.id).is_true()
		assert_int(entry.tiers.size()).override_failure_message(entry.id).is_greater(0)
		var last := 0
		for tier: Dictionary in entry.tiers:
			assert_int(int(tier.cost)).override_failure_message(entry.id).is_greater(last)
			last = int(tier.cost)
			assert_str(tier.get("desc", "")).override_failure_message(entry.id).is_not_empty()
		if entry.kind != "decor":
			assert_bool(entry.has("base")).override_failure_message(entry.id).is_true()

func test_buying_takes_credits_and_saves() -> void:
	GameState.credits = 500
	assert_bool(GameState.buy("engine")).is_true()
	assert_int(GameState.credits).is_equal(400)
	assert_bool(GameState.buy("hammock")).is_true()
	assert_bool(GameState.buy("hammock")).is_false()  # Only one hammock
	assert_bool(GameState.owns("hammock")).is_true()
	GameState.save()
	GameState.load_from_disk()
	assert_int(Upgrades.level(GameState.upgrades, "engine")).is_equal(1)
	assert_bool(GameState.owns("hammock")).is_true()

func test_stats_step_up_with_each_tier() -> void:
	assert_float(Upgrades.stat({}, "engine", "speed")).is_equal(Barge.MAX_SPEED)
	assert_float(Upgrades.stat({"engine": 2}, "engine", "speed")).is_greater(9.0)
	assert_float(Upgrades.stat({"hold": 1}, "hold", "holds")).is_equal(5.0)

func _ids(levels: Dictionary, shop: String) -> Array:
	return Upgrades.offers(levels, shop, 0).map(func(row: Dictionary) -> String: return row.id)

func test_shops_list_what_is_left_to_buy() -> void:
	assert_array(_ids({}, "hex")).is_equal(["buy:engine", "buy:hold", "buy:haul_winch", "buy:lamp"])
	assert_bool(Upgrades.offers({}, "hex", 0).all(func(r: Dictionary) -> bool: return not r.enabled)).is_true()
	assert_int(Upgrades.cost({}, "engine")).is_equal(100)
	var engine: Dictionary = Upgrades.offers({"engine": 2}, "hex", 10000)[0]
	assert_str(engine.id).is_equal("owned:engine")
	assert_bool(engine.enabled).is_false()
	assert_int(_ids({"radio": 1}, "catalogue").size()).is_equal(_ids({}, "catalogue").size() - 1)

func test_a_save_with_gear_no_longer_sold_still_loads_and_dresses_the_tug() -> void:
	GameState.upgrades = {"reel": 2, "sonar": 1, "tank": 3, "engine": 1}
	GameState.save()
	GameState.load_from_disk()
	assert_int(Upgrades.level(GameState.upgrades, "engine")).is_equal(1)
	assert_array(_ids(GameState.upgrades, "hex")).is_equal(["buy:engine", "buy:hold", "buy:haul_winch", "buy:lamp"])
	var rhoda: Rhoda = auto_free(Rhoda.new(null))
	rhoda.dress(GameState.upgrades)
	assert_int(rhoda.get_child_count()).is_greater(0)
