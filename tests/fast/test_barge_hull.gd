extends GdUnitTestSuite
# The tug against the ward: it slides, works its way round what it's pinned on, and lies still when there's no way round

const STEP := 1.0 / 60.0

var barge: Barge
var bumps := 0

func before_test() -> void:
	bumps = 0
	barge = auto_free(Barge.new())
	add_child(barge)
	barge.bob_scale = 0.0
	barge.bumped.connect(func(_impact: float, _at: Vector3) -> void: bumps += 1)

func _drive(stick: Vector2, seconds: float) -> void:
	for frame in roundi(seconds / STEP):
		barge.drive(stick, STEP)

func test_backed_up_against_the_lookout_it_goes_round() -> void:
	barge.position = Vector3(0, 0, 14.5)
	_drive(Vector2(0, 1), 20.0)
	assert_float(barge.position.z).is_greater(20.0)

func test_it_lies_still_against_a_wall_with_no_way_round() -> void:
	barge.position = Vector3(48, 0, -10)
	_drive(Vector2(1, 0), 6.0)
	var at := barge.position
	bumps = 0
	_drive(Vector2(1, 0), 10.0)
	assert_float(barge.position.distance_to(at)).is_less(0.3)
	assert_int(bumps).is_equal(0)

func test_held_into_a_pocket_it_gives_up_and_lies_still() -> void:
	barge.position = WardPlaces.SPOTS.canal
	_drive(Vector2(0, -1), 45.0)
	bumps = 0
	_drive(Vector2(0, -1), 10.0)
	assert_int(bumps).is_equal(0)

func test_letting_go_stops_the_freeing() -> void:
	barge.position = Vector3(0, 0, 14.5)
	_drive(Vector2(0, 1), 3.0)
	assert_float(barge.hull_shape.freeing_for).is_greater(0.0)
	_drive(Vector2.ZERO, 0.1)
	assert_float(barge.hull_shape.freeing_for).is_equal(0.0)

func test_it_turns_right_round_from_a_standstill_in_its_own_length() -> void:
	barge.position = Vector3(20, 0, 20)
	for frame in 180:
		barge.drive(Vector2(1, 0), STEP)
		if absf(angle_difference(barge.heading, -PI / 2)) < 0.1:
			break
	assert_float(absf(angle_difference(barge.heading, -PI / 2))).is_less(0.1)
	assert_float(barge.position.distance_to(Vector3(20, 0, 20))).is_less(4.2)
