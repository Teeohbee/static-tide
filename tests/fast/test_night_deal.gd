extends GdUnitTestSuite

const NIGHTS := 60

func _rng(dice: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	return rng

func _treasures_in(tonight: Array[Dictionary]) -> Array:
	return tonight.filter(func(it: Dictionary) -> bool: return it.has("id"))

func _all_but(left: int) -> Dictionary:
	var found := {}
	for it: Dictionary in Treasures.all().slice(left):
		found[it.id] = Treasures.HOME
	return found

func test_a_night_has_two_treasures_and_salvage_with_nothing_twice() -> void:
	for dice in NIGHTS:
		var tonight := NightDeal.deal(_rng(dice), 8, {}, false)
		var names := {}
		for it in tonight:
			names[it.name] = true
		assert_int(names.size()).is_equal(8)
		assert_int(_treasures_in(tonight).size()).is_equal(2)

func test_the_first_nights_nearest_patch_is_a_missing_item() -> void:
	for dice in NIGHTS:
		var tonight := NightDeal.deal(_rng(dice), 8, {}, true)
		assert_str(tonight[0].get("kind", "")).is_equal(Treasures.ITEM)
		assert_int(_treasures_in(tonight).size()).is_equal(2)

func test_treasures_turn_up_near_and_far() -> void:
	var where := {}
	for dice in NIGHTS:
		var tonight := NightDeal.deal(_rng(dice), 8, {}, false)
		for it: Dictionary in _treasures_in(tonight):
			where[tonight.find(it)] = true
	assert_int(where.size()).is_equal(8)

func test_what_you_have_never_comes_up_again_and_salvage_fills_the_gap() -> void:
	for left in 3:
		for dice in 10:
			var tonight := NightDeal.deal(_rng(dice), 8, _all_but(left), false)
			assert_int(tonight.size()).is_equal(8)
			assert_array(_treasures_in(tonight)).contains_exactly_in_any_order(Treasures.all().slice(0, left))

func test_something_still_on_the_tug_isnt_out_there_too() -> void:
	var found := _all_but(1)
	found[Treasures.all()[0].id] = Treasures.ABOARD
	assert_array(_treasures_in(NightDeal.deal(_rng(1), 8, found, false))).is_empty()

func test_everybody_lost_one_thing() -> void:
	var owners := {}
	for id in Treasures.ids(Treasures.ITEM):
		owners[Treasures.record(id).owner] = id
	assert_array(owners.keys()).contains_exactly_in_any_order(RooftopPlan.PEOPLE.keys())
	for who: String in owners:
		assert_str(Treasures.item_of(who)).is_equal(owners[who])

func test_every_treasure_can_be_landed_by_an_average_player() -> void:
	for record: Dictionary in Treasures.all():
		for flip: bool in [false, true]:
			for dice in 3:
				var haul := SteerPlayer.play(SalvageThing.new(record, flip), SteerPlayer.Skill.AVERAGE, _rng(dice))
				assert_bool(haul.landed).override_failure_message(record.id).is_true()

func test_no_kind_repeats_while_theres_a_nights_worth_you_havent_had() -> void:
	for dice in 5:
		var rng := _rng(dice)
		var had := []
		while SalvageThing.records().size() - had.size() >= 8:
			for it: Dictionary in NightDeal.deal(rng, 8, _all_but(0), false, had).slice(0, 4):
				assert_array(had).not_contains([it.name])
				had.append(it.name)

func test_the_last_new_kinds_are_always_out_there() -> void:
	var names := SalvageThing.records().map(func(it: Dictionary) -> String: return it.name)
	for dice in NIGHTS:
		var tonight := NightDeal.deal(_rng(dice), 8, {}, false, names.slice(3)).map(func(it: Dictionary) -> String: return it.name)
		assert_array(tonight).contains(names.slice(0, 3))
