extends GameSuite
# The catch card: the weight counts up, the stars stamp in one by one with rising chimes, a record or new entry
# gets a stamp, and the tenth-plus of a kind is a compact row.

func _card(landed: Dictionary) -> CatchCard:
	var card: CatchCard = auto_free(CatchCard.new())
	add_child(card)
	card.size = Vector2(1280, 800)
	card.show_catch(landed)
	return card

func _landed(id: String, weight: float, extra := {}) -> Dictionary:
	var landed := {"fish": FishDb.get_fish(id), "weight": weight, "is_new": false, "is_record": false, "old_best": 0.0,
		"count": 2, "compact": false, "released": false}
	landed.merge(extra, true)
	return landed

func _top_weight(id: String) -> float:
	return float(FishDb.get_fish(id).weight[1])

func test_the_weight_counts_up_from_nothing() -> void:
	var card := _card(_landed("chrome_carp", 2.0))
	assert_float(card.shown_weight()).is_equal(0.0)
	card._process(CatchCard.COUNT_SECONDS * 0.5)
	assert_float(card.shown_weight()).is_between(0.1, 1.99)
	card._process(CatchCard.COUNT_SECONDS)
	assert_float(card.shown_weight()).is_equal(2.0)

func test_each_star_chimes_a_step_higher_on_its_beat() -> void:
	var card := _card(_landed("chrome_carp", _top_weight("chrome_carp")))
	assert_int(card.stars).is_equal(3)
	Audio.cue_history.clear()
	for frame in 90:
		card._process(1.0 / 60.0)
	var chimes := Audio.cue_history.filter(func(c: String) -> bool: return c.begins_with("star_"))
	assert_array(chimes).is_equal(["star_1", "star_2", "star_3"])

func test_a_record_is_stamped_with_a_sting_and_a_new_entry_with_a_thud() -> void:
	var record := _card(_landed("chrome_carp", 2.0, {"is_record": true, "old_best": 1.5}))
	assert_str(record.stamp_text()).is_equal("NEW RECORD")
	Audio.cue_history.clear()
	record._process(record.stamp_at() + 0.01)
	assert_array(Audio.cue_history).contains(["record_sting"])
	var fresh := _card(_landed("chrome_carp", 2.0, {"is_new": true, "count": 1}))
	assert_str(fresh.stamp_text()).is_equal("NEW ENTRY")
	Audio.cue_history.clear()
	fresh._process(fresh.stamp_at() + 0.01)
	assert_array(Audio.cue_history).contains(["stamp"])
	assert_str(_card(_landed("chrome_carp", 2.0)).stamp_text()).is_equal("")

func test_a_compact_card_shows_the_weight_at_once_and_plays_nothing() -> void:
	var card := _card(_landed("chrome_carp", _top_weight("chrome_carp"), {"compact": true, "count": 12}))
	assert_float(card.shown_weight()).is_equal(_top_weight("chrome_carp"))
	Audio.cue_history.clear()
	card._process(1.0)
	assert_array(Audio.cue_history).is_empty()
