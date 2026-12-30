extends GdUnitTestSuite

const TURNS := 10  # Nights dealt

var _map: NightMap
var _places: HaulPlaces

func before() -> void:
	_map = NightMap.new()
	_places = HaulPlaces.new(_map)

func _dealt(is_first := false) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var nights: Array[Array] = []
	for i in TURNS:
		nights.append(_places.deal(rng, HaulNight.THINGS, is_first))
	return nights

func test_there_are_more_places_than_a_night_needs() -> void:
	assert_int(_places.all.size()).is_greater(HaulNight.THINGS * 2)

func test_every_place_is_open_water_with_a_way_there_from_home() -> void:
	for at in _places.all:
		assert_float(_map.clearance(at)).is_greater(HaulPlaces.ROOM - 0.01)
		assert_bool(_places.can_sail_to(at)).is_true()

func test_no_two_are_close_enough_to_confuse() -> void:
	for night in _dealt():
		assert_int(night.size()).is_equal(HaulNight.THINGS)
		for i in night.size():
			for j in i:
				assert_float((night[i] as Vector2).distance_to(night[j])).is_greater(HaulPlaces.APART - 0.01)

func test_a_night_has_some_near_home_and_some_far_out() -> void:
	for night in _dealt():
		var far := night.map(func(at: Vector2) -> float: return at.length())
		assert_float(far.min()).is_less(250.0)
		assert_float(far.max()).is_greater(350.0)

func test_the_first_night_starts_near_home_and_later_ones_lie_further_out() -> void:
	var near_home := func(night: Array) -> int: return night.filter(func(at: Vector2) -> bool: return at.length() < 250.0).size()
	for night in _dealt(true):
		assert_float((night[0] as Vector2).length()).is_less(200.0)
		assert_int(near_home.call(night)).is_greater_equal(3)
	for night in _dealt():
		assert_int(near_home.call(night)).is_between(1, 2)

func test_nothing_lies_at_home() -> void:
	for at in _places.all:
		assert_float(at.length()).is_greater(HaulNight.HAS_LEFT)

func test_home_is_seen_and_never_reached() -> void:
	assert_float(_map.clearance(Vector2(NightMap.EAST - 10.0, 0))).is_greater(BargeHull.RADIUS)
	assert_float(_map.clearance(Vector2(NightMap.EAST + 10.0, 0))).is_less(0.0)
	assert_float(NightMap.HOME.x - NightMap.EAST).is_greater(300.0)

func test_theres_room_to_stop_by_the_buoy_and_none_to_sail_through_it() -> void:
	assert_float(_map.clearance(NightMap.BUOY)).is_less(0.0)
	assert_float(NightMap.BUOY.length()).is_less(HaulNight.HOME_WITHIN)
	assert_bool(_places.can_sail_to(Vector2.ZERO)).is_true()

func test_every_light_can_be_sailed_to_and_has_something_near_it() -> void:
	for light in NightLandmarks.ALL:
		assert_bool(_places.by_lights.any(func(at: Vector2) -> bool: return at.distance_to(light) < HaulPlaces.BY_A_LIGHT.y)) \
			.override_failure_message("Nothing lies near the light at %s" % light).is_true()

func test_heading_for_a_light_pays_off_every_night() -> void:
	for night in _dealt() + _dealt(true):
		assert_int(night.filter(func(at: Vector2) -> bool: return at in _places.by_lights).size()).is_greater_equal(HaulPlaces.BY_LIGHTS)

func test_nothing_lit_under_the_water_can_be_hit() -> void:
	for along in range(int(DrownedStreet.REACH.x), int(DrownedStreet.REACH.y), 4):
		for across: float in [-30.0, -15.0, 0.0, 15.0]:
			if Vector2(along, across).distance_to(DrownedStreet.SIGN) > 4.0:
				assert_float(_map.clearance(DrownedStreet.on_the_map(along, across))).is_greater(BargeHull.RADIUS)
	for shop: Array in DrownedStreet.NORTH + DrownedStreet.SOUTH:
		assert_float(DrownedStreet.ROAD + float(shop[3])).is_less(-NightMap.KEEL.x - NightMap.KEEL.y)

func test_the_sea_and_the_things_in_it_are_lit_by_the_same_lamps() -> void:
	var lamps := RegEx.create_from_string("(?s)LAMP_COUNT = (\\d+);.*?LAMPS\\[LAMP_COUNT\\] = [^\\n]*\\n(.*?)[)}];.*?COLOURS\\[LAMP_COUNT\\] = [^\\n]*\\n(.*?)[)}];")
	var read := func(path: String) -> Array:
		return Array(lamps.search(FileAccess.get_file_as_string(path)).strings).slice(1)
	assert_array(read.call("res://night/night_picture.glsl")).is_equal(read.call("res://night/night_lights.gdshaderinc"))

func test_no_still_water_lies_over_what_is_lit_below() -> void:
	for at in _places.all:
		for ground in NightLandmarks.sunken_ground():
			assert_float(NightMap.outside(ground, at)).override_failure_message("%s" % at).is_greater(HaulPlaces.OFF_THE_LIGHTS - 0.01)

func test_no_place_turns_up_on_most_later_nights() -> void:
	const NIGHTS := 2000
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var times := {}
	for i in NIGHTS:
		for at in _places.deal(rng, HaulNight.THINGS, false):
			times[at] = int(times.get(at, 0)) + 1
	for at in _places.all:
		assert_float(float(times.get(at, 0)) / NIGHTS).override_failure_message("%s" % at).is_between(0.03, 0.45)

func test_the_first_nights_nearest_place_is_by_a_light() -> void:
	for night in _dealt(true):
		assert_bool(night[0] in _places.by_lights).is_true()
