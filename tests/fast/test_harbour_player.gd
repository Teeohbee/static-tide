extends GdUnitTestSuite
# The player's skinned model: planted feet on foot, and hands closed on the rod aboard. Measured on the model itself.

const DT := 1.0 / 60.0

func _probe(figure: Node3D, bone: String) -> BoneAttachment3D:
	var attachment := BoneAttachment3D.new()
	HarbourFigure.skeleton_of(figure).add_child(attachment)
	attachment.bone_name = bone
	return attachment

func test_a_planted_foot_stays_where_it_lands() -> void:
	var mover: Node3D = auto_free(Node3D.new())
	add_child(mover)
	var fisher := FisherFigure.new()
	mover.add_child(fisher)
	var foot := _probe(fisher.stand, "LeftFoot")
	var speed := Walker.SPEED
	var phase := 0.0
	var planted := Vector3.INF
	var worst := 0.0
	var lowest := INF
	for frame: int in 180:
		mover.position.z -= speed * DT
		phase += speed / Walker.step_length(speed) * DT
		fisher.animate(1.0, phase, speed, DT)
		await get_tree().process_frame
		lowest = minf(lowest, foot.global_position.y)
		var c := fposmod(phase, 2.0)
		if c < 0.1 or c > 0.9:
			planted = Vector3.INF
			continue
		if planted == Vector3.INF:
			planted = foot.global_position
		worst = maxf(worst, foot.global_position.distance_to(planted))
	assert_float(worst).is_less(0.03)
	assert_float(lowest).is_greater(0.05)  # The ankle, so the sole isn't through the floor

func test_a_planted_foot_is_flat_on_the_ground() -> void:
	var fisher: FisherFigure = auto_free(FisherFigure.new())
	add_child(fisher)
	var ankle := _probe(fisher.stand, "LeftFoot")
	var toe := _probe(fisher.stand, "LeftToe")
	for phase: float in [0.1, 0.5, 0.9]:
		for i: int in 3:
			fisher.animate(1.0, phase, Walker.SPEED)
			await get_tree().process_frame
		assert_float(ankle.global_position.y - toe.global_position.y).is_equal_approx(0.052, 0.02)

func test_the_palms_stay_on_the_rod_through_every_beat() -> void:
	var barge: Barge = auto_free(Barge.new())
	add_child(barge)
	barge.set_process(false)
	var hands := {"l": _probe(barge.fisher_figure, "LeftHand"), "r": _probe(barge.fisher_figure, "RightHand")}
	var beats := {
		"wait": func() -> void: pass,
		"wind": func() -> void: barge.wind(1.0),
		"whip": func() -> void: pass,
		"fight right": func() -> void: barge.strain(1.0, 1.0, DT, 1.0),
		"fight left": func() -> void: barge.strain(0.8, -1.0, DT, 0.6),
	}
	for beat: String in beats:
		if beat == "whip":
			barge.whip()
		var worst := {"l": 0.0, "r": 0.0}
		for frame: int in 60:
			(beats[beat] as Callable).call()
			barge._process(DT)
			var on_rod := {"l": barge.fisher.global_transform * barge.grip_point("l"), "r": barge.fisher.global_transform * barge.grip_point("r")}
			await get_tree().process_frame
			for side: String in hands:
				var palm: Vector3 = (hands[side] as BoneAttachment3D).global_transform * HarbourFigure.palm(side)
				worst[side] = maxf(worst[side], palm.distance_to(on_rod[side]))
		for side: String in worst:
			assert_float(worst[side]).override_failure_message("%s: %s palm off by %.3f m" % [beat, side, worst[side]]).is_less(0.03)
