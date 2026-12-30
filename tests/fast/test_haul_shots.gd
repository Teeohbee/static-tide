extends GdUnitTestSuite
# The film's route and the fixed views are places the tug can really be

const HaulShots := preload("res://tools/haul_shots.gd")

var _map := NightMap.new()
var _places := HaulPlaces.new(_map)

func test_the_film_keeps_to_water_she_can_sail() -> void:
	var curve := HaulShots.route()
	for metre in int(curve.get_baked_length()):
		var at := curve.sample_baked(metre)
		assert_float(_map.clearance(at)).override_failure_message("%d m along, at %s" % [metre, at]).is_greater(BargeHull.RADIUS)

func test_every_spot_is_open_water() -> void:
	for spot: String in HaulShots.SPOTS:
		assert_bool(_places.can_sail_to(HaulShots.SPOTS[spot])).override_failure_message(spot).is_true()
		assert_float(_map.clearance(HaulShots.SPOTS[spot])).override_failure_message(spot).is_greater(4.0)

func test_the_far_spots_are_as_far_from_the_buoy_as_they_say() -> void:
	for metres: int in [100, 300, 500]:
		assert_float(NightMap.BUOY.distance_to(HaulShots.SPOTS["%dm" % metres])).is_equal_approx(metres, 5.0)

func test_a_look_can_be_a_plain_heading() -> void:
	assert_float(HaulShots._heading_for(Vector2(60, 45), "near_home", "1.2")).is_equal(1.2)
	assert_float(HaulShots._heading_for(Vector2(60, 45), "near_home", "0.9:0.7")).is_equal(0.9)
