extends GdUnitTestSuite

const COATS := [Color(0.08, 0.08, 0.1), Color(0.22, 0.16, 0.12), Color(0.1, 0.2, 0.24), Color(0.32, 0.08, 0.1), Color(0.24, 0.24, 0.22),
	Color(0.12, 0.12, 0.15), Color(0.3, 0.26, 0.18)]

func _emit(spec: Dictionary) -> Dictionary:
	var m := ProcMesh.Merger.new()
	var g := ProcMesh.Merger.new()
	FigureKit.emit(m, g, FigureKit.glow_material(), Transform3D.IDENTITY, spec)
	var tris := {"solid": 0, "glow": 0}
	for key: Material in m._parts:
		tris.solid += m._parts[key].i.size() / 3
	for key: Material in g._parts:
		tris.glow += g._parts[key].i.size() / 3
	return tris

func test_the_crowd_stays_within_the_triangle_budget_in_any_pose() -> void:
	for pose: FigureKit.Pose in [FigureKit.Pose.STAND, FigureKit.Pose.WALK, FigureKit.Pose.SIT]:
		var built := _emit({"pose": pose, "archetype": "broad_coat", "coat_len": 1.0, "collar": true, "hat": "brim", "umbrella": 2,
			"bag": Color(0.3, 0.2, 0.1), "scarf": Color(0.5, 0.1, 0.1)})
		assert_int(built.solid + built.glow).override_failure_message("%s: %d" % [pose, built.solid + built.glow]).is_less_equal(FigureKit.TRIANGLE_BUDGET)

func test_the_crowd_stays_within_the_triangle_budget() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 300:
		var built := _emit(FigureKit.random_spec(rng, i % 4, COATS[i % COATS.size()], i % 3 == 0))
		assert_int(built.solid + built.glow).override_failure_message(str(i)).is_less_equal(FigureKit.TRIANGLE_BUDGET)

func test_the_crowd_wears_no_small_lit_parts_only_umbrellas_glow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 300:
		var built := _emit(FigureKit.random_spec(rng, i % 4, COATS[i % COATS.size()], false))
		assert_int(built.glow).override_failure_message(str(i)).is_equal(0)

func test_the_crowd_spends_the_same_dice_so_the_ward_does_not_move() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 200:
		FigureKit.random_spec(rng, i % 4, FigureKit.COATS[i % FigureKit.COATS.size()], i % 3 == 0)
	assert_int(rng.state).is_equal(-8512819275146164460)

func test_the_crowd_reads_under_neon_with_mid_tones_and_a_few_bright_coats() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var near_black := 0
	var saturated := 0
	var n := 500
	for i in n:
		var coat: Color = FigureKit.random_spec(rng, FigureKit.Pose.STAND, COATS[i % COATS.size()], false).coat
		if coat.get_luminance() < 0.1:
			near_black += 1
		if coat.s > 0.6 and coat.v > 0.5:
			saturated += 1
	assert_float(near_black / float(n)).is_less(0.45)
	assert_float(saturated / float(n)).is_between(0.03, 0.2)
