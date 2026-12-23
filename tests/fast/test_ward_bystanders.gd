extends GdUnitTestSuite
# The ward's silent extras stay out of the player's way

func test_each_stands_on_something_with_nothing_in_the_way() -> void:
	var solids := WardSolids.of_the_ward()
	for spot: Array in WardPlaces.bystanders():
		var at: Vector3 = spot[2]
		var who := "%s %d" % [spot[0], spot[1]]
		var ground := solids.floor_under(Vector2(at.x, at.z), at.y - 0.3, at.y + 0.3)
		assert_float(ground).override_failure_message("%s: floor at %.2f, feet at %.2f" % [who, ground, at.y]).is_equal_approx(at.y, 0.08)
		assert_array(WardFootprints.in_the_way(solids, at)).override_failure_message(who).is_empty()

func test_none_is_anywhere_the_player_can_walk() -> void:
	var decks := WardDecks.of_the_ward()
	for spot: Array in WardPlaces.bystanders():
		var at: Vector3 = spot[2]
		for way: Vector3 in [Vector3.ZERO, Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0), Vector3(0, 0, 0.5), Vector3(0, 0, -0.5)]:
			assert_bool(decks.is_on_a_deck(at + way)).override_failure_message("%s %d" % [spot[0], spot[1]]).is_false()

func test_no_two_look_the_same() -> void:
	var looks := {}
	for spot: Array in WardPlaces.bystanders():
		looks["%s %d" % [spot[0], spot[1]]] = true
	assert_int(looks.size()).is_equal(WardPlaces.bystanders().size())
