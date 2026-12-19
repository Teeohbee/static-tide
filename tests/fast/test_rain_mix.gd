extends GdUnitTestSuite
# How loud each rain layer sits for how hard it's raining and where the listener is

const PLACES := [RainMix.Place.STREET, RainMix.Place.WATER, RainMix.Place.INDOORS]

func _total(rain: float, place: RainMix.Place) -> float:
	var total := 0.0
	for amplitude: float in RainMix.amplitudes(rain, place).values():
		total += amplitude
	return total

func test_the_rain_gets_louder_as_it_rains_harder_wherever_you_are() -> void:
	for place: RainMix.Place in PLACES:
		var last := -1.0
		for step in 11:
			var total := _total(step / 10.0, place)
			assert_float(total).override_failure_message("place %d at rain %.1f" % [place, step / 10.0]).is_greater(last)
			last = total

func test_no_layer_gets_quieter_as_the_rain_builds() -> void:
	for place: RainMix.Place in PLACES:
		for layer: String in RainMix.LAYERS:
			assert_float(RainMix.amplitudes(1.0, place)[layer]).is_greater_equal(RainMix.amplitudes(0.3, place)[layer])

func test_a_dry_spell_is_silent() -> void:
	for place: RainMix.Place in PLACES:
		for db: float in RainMix.layers_db(0.0, place).values():
			assert_float(db).is_less_equal(RainMix.SILENT_DB)

func test_only_a_downpour_brings_in_the_heavy_rain() -> void:
	assert_float(RainMix.amplitudes(Calendar.RAIN.fog, RainMix.Place.STREET).heavy).is_equal(0.0)
	assert_float(RainMix.amplitudes(Calendar.RAIN.downpour, RainMix.Place.STREET).heavy).is_greater(0.5)

func test_on_the_water_you_hear_it_hitting_the_canal() -> void:
	assert_float(RainMix.amplitudes(0.5, RainMix.Place.WATER).water).is_greater(0.0)
	assert_float(RainMix.amplitudes(0.5, RainMix.Place.STREET).water).is_equal(0.0)

func test_indoors_the_roof_carries_the_rain_and_the_street_is_muffled() -> void:
	var inside := RainMix.amplitudes(1.0, RainMix.Place.INDOORS)
	var outside := RainMix.amplitudes(1.0, RainMix.Place.STREET)
	assert_float(inside.roof).is_greater(inside.heavy)
	assert_float(inside.heavy).is_less(outside.heavy / 4.0)
	assert_float(outside.roof).is_equal(0.0)
