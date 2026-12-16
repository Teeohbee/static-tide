extends GdUnitTestSuite

func _emit(spec: Dictionary) -> Dictionary:
	var m := ProcMesh.Merger.new()
	var g := ProcMesh.Merger.new()
	FigureKit.emit(m, g, FigureKit.glow_material(), Transform3D.IDENTITY, spec)
	var tris := {"solid": 0, "glow": 0}
	for key in m._parts:
		tris.solid += m._parts[key].i.size() / 3
	for key in g._parts:
		tris.glow += g._parts[key].i.size() / 3
	return tris

const EVERYTHING := {
	"archetype": "broad_coat", "coat_len": 1.0, "collar": true, "hat": "brim", "umbrella": 2, "bag": Color(0.3, 0.2, 0.1),
	"scarf": Color(0.5, 0.1, 0.1), "led_trim": Color(0.2, 0.9, 1.0), "tech_collar": true, "braids": Color(0.1, 0.1, 0.1),
	"mask": Color(0.2, 0.2, 0.22), "pattern": Color(0.9, 0.8, 0.2), "sideburns": true, "moustache": true,
}

func test_each_piece_of_kit_adds_to_the_figure() -> void:
	var plain := _emit({})
	for part in ["led_trim", "braids", "mask", "pattern"]:
		var dressed := _emit({part: EVERYTHING[part]})
		assert_int(dressed.solid + dressed.glow).override_failure_message(part).is_greater(plain.solid + plain.glow)
	var collared := _emit({"tech_collar": true})
	assert_int(collared.solid).is_greater(plain.solid)
	assert_int(collared.glow).is_greater(plain.glow)

func test_led_trims_and_braid_tips_glow_so_they_catch_the_bloom() -> void:
	var plain := _emit({})
	assert_int(_emit({"led_trim": EVERYTHING.led_trim}).glow).is_greater(plain.glow)
	assert_int(_emit({"braids": EVERYTHING.braids}).glow).is_greater(plain.glow)

func test_the_whole_new_wardrobe_on_one_figure_stays_within_the_triangle_budget() -> void:
	for pose in [FigureKit.Pose.STAND, FigureKit.Pose.WALK, FigureKit.Pose.SIT]:
		var built := _emit({"pose": pose, "archetype": "broad_coat", "coat_len": 1.0, "led_trim": EVERYTHING.led_trim,
			"tech_collar": true, "braids": EVERYTHING.braids, "mask": EVERYTHING.mask, "pattern": EVERYTHING.pattern})
		assert_int(built.solid + built.glow).override_failure_message("%s: %d" % [pose, built.solid + built.glow]).is_less_equal(FigureKit.TRIANGLE_BUDGET)

func test_the_crowd_stays_within_the_triangle_budget() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 300:
		var built := _emit(FigureKit.random_spec(rng, i % 4, DistrictKit.COATS[i % DistrictKit.COATS.size()], i % 3 == 0))
		assert_int(built.solid + built.glow).override_failure_message(str(i)).is_less_equal(FigureKit.TRIANGLE_BUDGET)

func test_the_crowd_wears_some_of_the_new_kit() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var worn := {"led_trim": 0, "tech_collar": 0, "braids": 0, "mask": 0, "pattern": 0}
	for i in 400:
		var spec := FigureKit.random_spec(rng, FigureKit.Pose.STAND, DistrictKit.COATS[i % DistrictKit.COATS.size()], false)
		for part in worn:
			var value = spec.get(part, FigureKit.DEFAULTS[part])
			if (value is bool and value) or (value is Color and value.a > 0.0):
				worn[part] += 1
	for part in worn:
		assert_int(worn[part]).override_failure_message(part).is_between(12, 140)

func test_the_crowd_reads_under_neon_with_mid_tones_and_a_few_bright_coats() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var near_black := 0
	var saturated := 0
	var n := 500
	for i in n:
		var coat: Color = FigureKit.random_spec(rng, FigureKit.Pose.STAND, DistrictKit.COATS[i % DistrictKit.COATS.size()], false).coat
		if coat.get_luminance() < 0.1:
			near_black += 1
		if coat.s > 0.6 and coat.v > 0.5:
			saturated += 1
	assert_float(near_black / float(n)).is_less(0.45)
	assert_float(saturated / float(n)).is_between(0.03, 0.2)

func _points(merger: ProcMesh.Merger) -> PackedVector3Array:
	var points := PackedVector3Array()
	for key in merger._parts:
		points.append_array(merger._parts[key].v)
	return points

func test_braid_tips_hang_clear_of_the_coat_on_every_build() -> void:
	for archetype in FigureKit.ARCHETYPES:
		var plain_m := ProcMesh.Merger.new()
		FigureKit.emit(plain_m, ProcMesh.Merger.new(), FigureKit.glow_material(), Transform3D.IDENTITY, {"archetype": archetype})
		var m := ProcMesh.Merger.new()
		var g := ProcMesh.Merger.new()
		FigureKit.emit(m, g, FigureKit.glow_material(), Transform3D.IDENTITY, {"archetype": archetype, "braids": Color(0.1, 0.1, 0.1)})
		var body := _points(plain_m)
		for tip in _points(g):
			if tip.z < 0.05:
				continue
			var back := -INF
			for p in body:
				if absf(p.y - tip.y) < 0.03 and absf(p.x - tip.x) < 0.05:
					back = maxf(back, p.z)
			assert_float(tip.z).override_failure_message("%s: tip %.3f, coat %.3f" % [archetype, tip.z, back]).is_greater(back)
