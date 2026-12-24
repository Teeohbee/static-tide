extends GdUnitTestSuite

const DT := 1.0 / 60.0

func _haul(thing_name: String) -> SteerHaul:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return SteerHaul.new(SalvageThing.named(thing_name), rng)

func test_the_view_keeps_up_with_a_fast_load() -> void:
	var haul := _haul("Tin trunk")
	var view := SonarView.new()
	haul.lift = 3.0
	for i in 120:
		view.follow(haul, DT)
	var clear := haul.lift - view.bottom
	for i in 60:
		haul.lift += 5.0 * DT
		view.follow(haul, DT)
	assert_float(haul.lift - view.bottom).is_equal_approx(clear, 0.02)

func test_the_next_gap_is_the_first_one_off_the_top() -> void:
	var haul := _haul("Tin trunk")
	var view := SonarView.new()
	assert_object(view.next_above(haul)).is_same(haul.storeys[0])
	view.bottom = haul.storeys[0].top - SonarView.TALL - 0.1
	assert_object(view.next_above(haul)).is_same(haul.storeys[0])
	view.bottom += 0.2
	assert_object(view.next_above(haul)).is_same(haul.storeys[1])
	view.bottom = SteerHaul.DEEP
	assert_object(view.next_above(haul)).is_null()
