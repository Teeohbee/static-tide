extends GameSuite
# The fisher walks with planted feet, stepping on each footfall; everybody breathes, and the
# named cast shift their weight and fidget

const DT := 1.0 / 120.0

var _nodes: Array[Node] = []

func after_test() -> void:
	super()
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

func test_a_jogging_foot_stays_planted_while_it_is_down() -> void:
	var mover: Node3D = _keep(Node3D.new())
	var fisher := FisherFigure.new()
	mover.add_child(fisher)
	var phase := 0.0
	var planted := Vector3.INF
	for frame in 240:
		mover.position.z -= Walker.JOG_SPEED * DT
		phase += Walker.JOG_SPEED / Walker.step_length(Walker.JOG_SPEED) * DT
		fisher.animate(1.0, phase, Walker.JOG_SPEED)
		var c := fposmod(phase, 2.0)
		if c < 0.03 or c > FisherFigure.JOG_CONTACT - 0.03:
			planted = Vector3.INF
			continue
		var at := _ankle(fisher, "l")
		if planted == Vector3.INF:
			planted = at
		assert_float(at.distance_to(planted)).is_less(0.02)

func test_a_jog_has_both_feet_off_the_ground_between_steps() -> void:
	var fisher: FisherFigure = _keep(FisherFigure.new())
	fisher.animate(0.0, 0.0, 0.0)
	var ground := _ankle(fisher, "l").y
	fisher.animate(1.0, 0.75, Walker.JOG_SPEED)
	for side: String in ["l", "r"]:
		assert_float(_ankle(fisher, side).y).override_failure_message(side).is_greater(ground + 0.03)

func test_the_head_stays_nearly_level_at_a_jog() -> void:
	var fisher: FisherFigure = _keep(FisherFigure.new())
	var heights: Array[float] = []
	for step in 40:
		fisher.animate(1.0, step * 0.05, Walker.JOG_SPEED)
		heights.append(_segment(fisher, "pelvis").position.y)
	assert_float(heights.max() - heights.min()).is_less(0.1)

func _everyone() -> Dictionary:
	var fisher := FisherFigure.new()
	add_child(auto_free(fisher))
	var people := {"the fisher": HarbourActor.new(fisher.stand)}
	for id: String in ["rui", "hex", "courier", "watcher", "bo", "yuki", "regular"]:
		var figure: Node3D = auto_free(HarbourCast.play(id))
		add_child(figure)
		people[id] = HarbourActor.new(figure)
	return people

func test_everybody_breathes_where_they_stand() -> void:
	var people := _everyone()
	var paths := {}
	for who: String in people:
		await (people[who] as HarbourActor).mark()
		paths[who] = AABB((people[who] as HarbourActor).at("Head").origin, Vector3.ZERO)
	await (people.rui as HarbourActor).run(4.0, func() -> void:
		for who: String in people:
			paths[who] = (paths[who] as AABB).expand((people[who] as HarbourActor).at("Head").origin))
	for who: String in paths:
		assert_float((paths[who] as AABB).size.length()).override_failure_message("%s %s" % [who, paths[who]]).is_between(0.005, 0.06)

func test_rui_and_hex_shift_their_weight() -> void:
	for id: String in WardPlaces.LOCALS:
		var local := await HarbourActor.local(self, id)
		local.idle.fidget = {}
		var roll := [0.0, 0.0]
		await local.run(16.0, func() -> void:
			var lean := local.turned("Chest").z
			roll[0] = minf(roll[0], lean)
			roll[1] = maxf(roll[1], lean))
		assert_float(roll[1] - roll[0]).override_failure_message("%s %s" % [id, roll]).is_greater(0.04)

func test_in_the_ward_rui_stirs_and_hex_reaches_for_the_visor_then_both_come_back_to_rest() -> void:
	var ward: Ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward._start_game(true)
	var rui := HarbourActor.new(ward.builder.locals.rui)
	var hex := HarbourActor.new(ward.builder.locals.hex)
	await rui.mark()
	await hex.mark()
	for local: HarbourActor in [rui, hex]:
		local.idle._fidget_at = 0.0
	var seen := {"ladle out": 0, "at the visor": INF}
	await rui.run(3.0, func() -> void:
		var ladle := rui.moved("RightHand")
		if ladle.z < -0.1 and ladle.y < -0.08:
			seen["ladle out"] += 1
		seen["at the visor"] = minf(seen["at the visor"], hex.at("RightHand").origin.distance_to(hex.at("Head").origin)))
	assert_int(seen["ladle out"]).override_failure_message(str(seen)).is_greater(90)
	assert_float(seen["at the visor"]).override_failure_message(str(seen)).is_less(0.35)
	await rui.run(2.0)
	for local: HarbourActor in [rui, hex]:
		assert_float(local.moved("RightHand").length()).is_less(0.05)

func test_standing_about_the_fisher_looks_up_at_the_sky_and_back() -> void:
	var fisher := FisherFigure.new()
	add_child(auto_free(fisher))
	var body := HarbourActor.new(fisher.stand)
	await body.mark()
	fisher.idle._fidget_at = 0.0
	var up := [0.0]
	var stand := func() -> void:
		fisher.animate(0.0, 0.0, 0.0, 1.0 / 60.0)
		up[0] = maxf(up[0], body.turned("Head").x)
	await body.run(3.0, stand)
	assert_float(up[0]).is_greater(0.3)
	await body.run(0.5, stand)
	assert_float(body.turned("Head").x).is_equal_approx(0.0, 0.1)
