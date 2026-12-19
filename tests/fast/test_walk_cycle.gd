extends GdUnitTestSuite
# The fisher walks with planted feet, stepping on each footfall; the named cast breathe, shift their weight and fidget

const DT := 1.0 / 120.0

var _nodes: Array[Node] = []

func after_test() -> void:
	for n in _nodes:
		n.free()
	_nodes.clear()

func _keep(n: Node) -> Node:
	_nodes.append(n)
	return n

func _to_root(node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	while node:
		xf = node.transform * xf
		node = node.get_parent() as Node3D
	return xf

func _ankle(fisher: FisherFigure, side: String) -> Vector3:
	var shin: Node3D = fisher.find_child("shin_" + side, true, false)
	return _to_root(shin) * (shin.get_meta("tip") as Vector3)

func _segment(figure: Node3D, seg: String) -> Node3D:
	return figure.find_child(seg, true, false)

func test_a_stance_foot_stays_planted_at_three_speeds_and_any_stride() -> void:
	for run: Vector2 in [Vector2(0.8, 1.0), Vector2(1.6, 1.0), Vector2(Walker.SPEED, 1.0), Vector2(1.1, 0.5), Vector2(Walker.SPEED, 0.65)]:
		var speed := run.x
		var mover: Node3D = _keep(Node3D.new())
		var fisher := FisherFigure.new()
		mover.add_child(fisher)
		var phase := 0.0
		var planted := Vector3.INF
		var worst := 0.0
		for frame in 480:
			mover.position.z -= speed * DT
			phase += speed / Walker.step_length(speed) * DT
			fisher.animate(run.y, phase, speed)
			var c := fposmod(phase, 2.0)
			if c < 0.1 or c > 0.9:
				planted = Vector3.INF
				continue
			var at := _ankle(fisher, "l")
			if planted == Vector3.INF:
				planted = at
			worst = maxf(worst, at.distance_to(planted))
		assert_float(worst).override_failure_message("%.1f m/s at stride %.2f slid %.3f m" % [speed, run.y, worst]).is_less(0.02)

func test_each_step_lands_its_foot_out_in_front() -> void:
	var fisher: FisherFigure = _keep(FisherFigure.new())
	var speed := Walker.SPEED
	var length := Walker.step_length(speed)
	for phase: float in [0.0, 2.0]:
		fisher.animate(1.0, phase, speed)
		assert_float(_ankle(fisher, "r").z - _ankle(fisher, "l").z).is_equal_approx(length, 0.02)
	fisher.animate(1.0, 1.0, speed)
	assert_float(_ankle(fisher, "l").z - _ankle(fisher, "r").z).is_equal_approx(length, 0.02)

func test_the_swinging_foot_clears_the_ground() -> void:
	var fisher: FisherFigure = _keep(FisherFigure.new())
	fisher.animate(1.0, 1.5, Walker.SPEED)
	assert_float(_ankle(fisher, "l").y - _ankle(fisher, "r").y).is_greater(0.06)

func test_longer_steps_at_a_faster_walk() -> void:
	assert_float(Walker.step_length(Walker.SPEED)).is_greater(Walker.step_length(1.0))
	assert_float(Walker.step_length(Walker.BRISK_SPEED)).is_less_equal(0.7)

func test_standing_still_the_legs_are_at_rest() -> void:
	var fisher: FisherFigure = _keep(FisherFigure.new())
	fisher.animate(0.0, 0.37, 0.0)
	for seg: String in ["thigh_l", "shin_l", "thigh_r", "shin_r"]:
		assert_float(_segment(fisher, seg).quaternion.get_angle()).override_failure_message(seg).is_less(0.01)

func test_the_arms_swing_against_the_legs() -> void:
	var fisher: FisherFigure = _keep(FisherFigure.new())
	fisher.animate(1.0, 0.0, Walker.SPEED)  # Left foot out in front
	var left_hand := _to_root(_segment(fisher, "forearm_l")) * (_segment(fisher, "forearm_l").get_meta("tip") as Vector3)
	var right_hand := _to_root(_segment(fisher, "forearm_r")) * (_segment(fisher, "forearm_r").get_meta("tip") as Vector3)
	assert_float(right_hand.z).is_less(left_hand.z - 0.1)

func test_standing_figures_breathe_and_shift_their_weight() -> void:
	var figure: Node3D = _keep(FigureKit.make({}))
	var idle := FigureIdle.attach(figure, "", 1)
	var torso := _segment(figure, "torso")
	var scales := []
	var sway := 0.0
	for frame in 1200:
		idle._process(0.01)
		scales.append(torso.scale.y)
		sway = maxf(sway, absf(torso.rotation.z))
	assert_float(scales.max() - 1.0).is_between(0.004, 0.0101)
	assert_float(1.0 - scales.min()).is_between(0.004, 0.0101)
	assert_float(sway).is_greater(0.01)

func test_each_of_the_named_cast_has_a_fidget_that_comes_back_to_rest() -> void:
	for fidget: String in ["sky", "visor", "wipe"]:
		var figure: Node3D = _keep(FigureKit.make({}))
		var idle := FigureIdle.attach(figure, fidget, 2)
		var moved := 0.0
		for frame in 3000:
			idle._process(0.01)
			moved = maxf(moved, _segment(figure, "head").quaternion.get_angle() + _segment(figure, "upper_arm_r").quaternion.get_angle())
		assert_float(moved).override_failure_message(fidget).is_greater(0.3)
		var clip: Dictionary = FigureIdle.FIDGETS[fidget]
		assert_dict(FigurePose.sample(clip, clip["length"])).override_failure_message(fidget).is_empty()

func test_the_cast_pick_their_fidgets() -> void:
	assert_str(FisherFigure.FIDGET).is_equal("sky")
	assert_str(WardBuilder.FIDGETS.rui).is_equal("wipe")
	assert_str(WardBuilder.FIDGETS.hex).is_equal("visor")
