extends GdUnitTestSuite

func test_reading_takes_as_long_as_there_are_words() -> void:
	assert_float(Fleeting.seconds_to_read("Ease off  //  to head home.")).is_equal(2.0)

func test_a_long_line_gone_too_soon_is_caught() -> void:
	var shown: Array[Dictionary] = [Fleeting.of_toast("Too short to miss."), {"text": "Gone", "stays": 0.1, "needs": 0.4}]
	assert_array(Fleeting.too_quick(shown).map(func(it: Dictionary) -> String: return it.text)).is_equal(["Gone"])

func test_every_choice_of_words_is_found_in_the_source() -> void:
	var source := "hud.say(\"Full.\" if is_full else \"Room for %d.\" % (4 - n))\nhud.hint(\"Stays\")\nhud.say(text)"
	assert_array(Fleeting.said_in(source)).is_equal(["Full.", "Room for 3."])

func test_the_nights_own_words_are_found() -> void:
	assert_array(Fleeting.said_at_sea()).contains(["Scraped it.", "Ease off to head home."])
