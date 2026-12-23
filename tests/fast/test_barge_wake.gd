extends GdUnitTestSuite
# The barge's wake in the scene: under way it trails a ribbon and throws spray at speed.

const STEP := 1.0 / 60.0

var barge: Barge

func before_test() -> void:
	barge = auto_free(Barge.new())
	add_child(barge)
	barge.position = Vector3(20, 0, 12)
	barge.heading = -PI / 2  # East, down the main canal

func _sail_for(stick: Vector2, seconds: float) -> void:
	for frame in roundi(seconds / STEP):
		Helmsman.sail(barge, stick, STEP)
		barge._process(STEP)

func test_under_way_the_stern_trails_a_wake() -> void:
	_sail_for(Vector2(1, 0), 1.5)
	assert_int(barge.wake.trail.points.size()).is_greater(3)
	var stern_side: Vector3 = barge.wake.trail.points[-1].at - barge.global_position
	assert_float(stern_side.dot(barge.forward())).is_less(0.0)

func test_at_top_speed_the_bow_throws_spray() -> void:
	_sail_for(Vector2(1, 0), 2.5)
	assert_bool(barge.wake._spray.emitting).is_true()

func test_letting_go_stops_the_spray_and_the_wake_dies_away() -> void:
	_sail_for(Vector2(1, 0), 2.5)
	_sail_for(Vector2.ZERO, WakeTrail.LIFETIME + 6.0)
	assert_bool(barge.wake._spray.emitting).is_false()
