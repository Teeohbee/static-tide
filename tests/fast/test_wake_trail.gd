extends GdUnitTestSuite
# The barge's wake: a trail of points dropped behind the stern as it goes, widening and fading with age, plus the
# bow's spray and the ripple ring the water shader draws round the hull.

const STEP := 1.0 / 60.0
const SIDE := Vector3.RIGHT

var trail: WakeTrail

func before_test() -> void:
	trail = WakeTrail.new()

func _sail(speed: float, seconds: float, strength := 1.0) -> void:
	var stern := Vector3.ZERO
	for frame in roundi(seconds / STEP):
		stern.z += speed * STEP
		trail.step(stern, SIDE, strength, STEP)

func test_a_barge_at_rest_leaves_no_wake() -> void:
	for frame in 120:
		trail.step(Vector3.ZERO, SIDE, 0.0, STEP)
	assert_int(trail.points.size()).is_equal(0)

func test_under_way_it_drops_points_a_spacing_apart() -> void:
	_sail(3.0, 1.0)
	assert_int(trail.points.size()).is_between(5, 7)
	assert_float(trail.points[1].at.distance_to(trail.points[0].at)).is_greater_equal(WakeTrail.SPACING)

func test_it_never_holds_more_than_its_cap() -> void:
	_sail(40.0, 3.0)
	assert_int(trail.points.size()).is_less_equal(WakeTrail.MAX_POINTS)

func test_a_point_is_gone_once_its_lifetime_is_up() -> void:
	_sail(3.0, 0.5)
	for frame in roundi(WakeTrail.LIFETIME / STEP) + 1:
		trail.step(Vector3(0, 0, 1.5), SIDE, 0.0, STEP)
	assert_int(trail.points.size()).is_equal(0)

func test_the_ribbon_widens_and_fades_with_age() -> void:
	_sail(3.0, 1.5)
	var ribbon := trail.ribbon()
	var oldest: Dictionary = ribbon[0]
	var newest: Dictionary = ribbon[ribbon.size() - 1]
	assert_float(oldest.left.distance_to(oldest.right)).is_greater(newest.left.distance_to(newest.right))
	assert_float(oldest.alpha).is_less(newest.alpha)

func test_a_slow_barge_leaves_a_fainter_wake() -> void:
	_sail(3.0, 1.0, 0.3)
	var faint: float = trail.ribbon()[-1].alpha
	trail = WakeTrail.new()
	_sail(3.0, 1.0, 1.0)
	assert_float(faint).is_less(trail.ribbon()[-1].alpha)

func test_the_ribbon_lies_flat_either_side_of_the_track() -> void:
	_sail(3.0, 1.0)
	var piece: Dictionary = trail.ribbon()[0]
	assert_float(piece.left.y).is_equal(piece.right.y)
	assert_float(((piece.left + piece.right) * 0.5).x).is_equal_approx(0.0, 0.0001)

func test_the_bow_throws_spray_only_past_sixty_percent() -> void:
	assert_bool(WakeTrail.spraying(0.55)).is_false()
	assert_bool(WakeTrail.spraying(0.65)).is_true()

func test_the_water_hears_about_the_hull_only_when_it_has_moved_enough() -> void:
	assert_bool(WakeTrail.worth_sending(Vector3(0, 0, 0.5), Vector3(0.01, 0, 0.5))).is_false()
	assert_bool(WakeTrail.worth_sending(Vector3(0, 0, 0.5), Vector3(0.2, 0, 0.5))).is_true()
	assert_bool(WakeTrail.worth_sending(Vector3(0, 0, 0.5), Vector3(0, 0, 0.6))).is_true()

func test_coming_to_rest_always_tells_the_water() -> void:
	assert_bool(WakeTrail.worth_sending(Vector3(0, 0, 0.03), Vector3(0, 0, 0.0))).is_true()
	assert_bool(WakeTrail.worth_sending(Vector3(0, 0, 0.0), Vector3(0, 0, 0.0))).is_false()
