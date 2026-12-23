extends GdUnitTestSuite
# The fisher at the helm: sat in the stern with a hand on the tiller, which goes over with the rudder; at the bow
# with the rod only to fish.

const DT := 1.0 / 60.0

var barge: Barge

func before_test() -> void:
	barge = auto_free(Barge.new())
	add_child(barge)
	barge.position = Vector3(20, 0, 20)
	barge.bob_scale = 0.0

func _steer(rudder: float, throttle: float, seconds: float) -> void:
	for frame in roundi(seconds / DT):
		barge.drive(rudder, throttle, DT)
		barge._process(DT)

func _hand_off_the_tiller() -> float:
	return (barge.fisher.transform * HarbourFigure.held_at(barge.fisher_figure, "l")).distance_to(barge.tiller_grip())

func test_at_the_helm_the_fisher_is_in_the_stern_and_the_rod_is_put_away() -> void:
	barge.go_to_helm()
	assert_float(barge.fisher.position.z).is_greater(3.0)
	assert_bool(barge.rod_mount.visible).is_false()

func test_at_the_bow_the_fisher_has_the_rod_again_and_stands_up() -> void:
	_steer(0.0, 0.0, 0.5)
	var standing := _face_above_the_feet()
	barge.go_to_helm()
	_steer(0.0, 0.0, 0.5)
	assert_float(_face_above_the_feet()).is_less(standing - 0.3)
	barge.go_to_bow()
	_steer(0.0, 0.0, 0.5)
	assert_vector(barge.fisher.position).is_equal(Barge.BOW_DECK)
	assert_bool(barge.rod_mount.visible).is_true()
	assert_float(_face_above_the_feet()).is_equal_approx(standing, 0.001)

func _face_above_the_feet() -> float:
	return barge.hull.to_local(barge.fisher_face()).y - barge.fisher.position.y

func test_a_hand_stays_on_the_tiller_however_the_barge_is_steered() -> void:
	barge.go_to_helm()
	for controls: Vector2 in [Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		for frame in 40:
			barge.drive(controls.x, controls.y, DT)
			barge._process(DT)
			assert_float(_hand_off_the_tiller()).override_failure_message("rudder %.0f throttle %.0f" % [controls.x, controls.y]).is_less(0.02)

func test_the_tiller_goes_over_the_other_way_to_the_turn() -> void:
	barge.go_to_helm()
	var amidships := barge.tiller_grip().x
	_steer(-1.0, 0.0, 0.5)
	assert_float(barge.tiller_grip().x).is_greater(amidships + 0.05)
	_steer(1.0, 0.0, 1.0)
	assert_float(barge.tiller_grip().x).is_less(amidships - 0.05)

func test_going_astern_the_fisher_looks_back() -> void:
	barge.go_to_helm()
	_steer(0.0, 0.0, 0.5)
	var head: Node3D = barge.fisher_figure.get_meta("segments").head
	var ahead := FigurePose.in_figure(barge.fisher_figure, head).basis.get_euler().y
	_steer(0.0, -1.0, 0.8)
	assert_float(absf(angle_difference(ahead, FigurePose.in_figure(barge.fisher_figure, head).basis.get_euler().y))).is_greater(0.8)

func test_the_pilot_sits_clear_of_the_awning_whatever_is_aboard() -> void:
	barge.go_to_helm()
	_steer(0.0, 0.0, 0.2)
	assert_float(barge.hull.to_local(barge.fisher_face()).y + 0.2).is_less(2.33)
