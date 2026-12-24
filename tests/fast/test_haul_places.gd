extends GdUnitTestSuite

const TURNS := 10  # Nights dealt

var _map: NightMap
var _places: HaulPlaces

func before() -> void:
	_map = NightMap.new()
	_places = HaulPlaces.new(_map)

func _dealt() -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var nights: Array[Array] = []
	for i in TURNS:
		nights.append(_places.deal(rng, HaulNight.THINGS))
	return nights

func test_there_are_more_places_than_a_night_needs() -> void:
	assert_int(_places.all.size()).is_greater(HaulNight.THINGS * 2)

func test_every_place_is_open_water_with_a_way_there_from_home() -> void:
	for at in _places.all:
		assert_float(_map.clearance(at)).is_greater(HaulPlaces.ROOM - 0.01)
	for at in _places.deal(RandomNumberGenerator.new(), HaulNight.THINGS):
		assert_int(_places.way(Vector2.ZERO, at).size()).is_greater(5)

func test_no_two_are_close_enough_to_confuse() -> void:
	for night in _dealt():
		assert_int(night.size()).is_equal(HaulNight.THINGS)
		for i in night.size():
			for j in i:
				assert_float((night[i] as Vector2).distance_to(night[j])).is_greater(HaulPlaces.APART - 0.01)

func test_a_night_has_some_near_home_and_some_far_out() -> void:
	for night in _dealt():
		var far := night.map(func(at: Vector2) -> float: return at.length())
		assert_float(far.min()).is_less(200.0)
		assert_float(far.max()).is_greater(350.0)

func test_nothing_lies_at_home() -> void:
	for at in _places.all:
		assert_float(at.length()).is_greater(HaulNight.HAS_LEFT)
