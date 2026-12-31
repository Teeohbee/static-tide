extends GdUnitTestSuite
# A strike's light, and that nothing in a storm flashes fast enough to do harm

const STEP := 1.0 / 60.0
const MOST := 3  # Flashes in any second

func _lightning(effects: int) -> Lightning:
	var made := Lightning.new()
	made.effects = effects
	return made

func _seen(made: Lightning, closeness: float) -> PackedFloat32Array:
	var seen := PackedFloat32Array()
	made.strike(closeness)
	for frame in 180:
		seen.append(made.light)
		made.step(STEP)
	return seen

func test_a_near_strike_is_brighter_and_both_are_soon_over() -> void:
	var near := _seen(_lightning(GameSettings.EFFECTS_FULL), 1.0)
	var far := _seen(_lightning(GameSettings.EFFECTS_FULL), 0.0)
	assert_float(near[0]).is_equal(1.0)
	assert_float(far[0]).is_between(0.3, 0.8)
	assert_float(near[60]).is_zero()

func test_reduced_is_dim_and_never_jumps() -> void:
	var seen := _seen(_lightning(GameSettings.EFFECTS_REDUCED), 1.0)
	assert_float(Array(seen).max()).is_between(0.1, 0.35)
	for i in seen.size() - 1:
		assert_float(absf(seen[i + 1] - seen[i])).is_less(0.03)
	assert_float(seen[-1]).is_zero()

func test_off_shows_nothing() -> void:
	assert_float(Array(_seen(_lightning(GameSettings.EFFECTS_OFF), 1.0)).max()).is_zero()

func test_turning_effects_off_puts_out_a_strike() -> void:
	var made := _lightning(GameSettings.EFFECTS_FULL)
	made.strike(1.0)
	made.effects = GameSettings.EFFECTS_OFF
	assert_float(made.light).is_zero()

func test_strikes_come_many_seconds_apart() -> void:
	var clock := ThunderClock.new(3)
	var since := INF
	for frame in 36000:
		since += STEP
		for event: Dictionary in clock.advance(STEP, true):
			if event.kind == "flash":
				assert_float(since).is_greater(10.0)
				since = 0.0

func test_no_sign_stutters_more_than_three_times_a_second() -> void:
	var shader := FileAccess.get_file_as_string("res://world_v2/look/ward_surface.gdshaderinc")
	var changes := RegEx.create_from_string("STUTTERS = ([\\d.]+);").search(shader).get_string(1).to_float()
	assert_float(changes / 2.0).is_less(MOST)
	assert_str(shader).contains("float held = floor(ward_time * STUTTERS) / STUTTERS;")
	var neon := shader.get_slice("if (r == NEON) {\n		float d", 1).get_slice("vec3 off", 0)
	assert_int(neon.count("held * ")).is_equal(4)
	assert_int(neon.count("ward_time")).is_equal(1)
