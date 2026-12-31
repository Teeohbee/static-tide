extends GameSuite
# At the console in a storm: the sonar can be read, and the line still goes into the water

const STEP := 1.0 / 60.0
const SECONDS := 60.0
const OPEN_SEA := Vector2(-270, 60)
const WASHLINE := Vector2(-520, 168)
const FRAME := Vector2(1280, 800)

var out: NightOut

func before_test() -> void:
	super()
	out = auto_free((load(NightOut.SCENE) as PackedScene).instantiate())
	add_child(out)
	out.set_process(false)

func _measure(weather: String, at: Vector2) -> Dictionary:
	out.cast_off(weather)
	out.barge.position = Vector3(at.x, 0, at.y)
	out.barge.at_work = true
	var lowest := Vector2.INF
	var highest := -Vector2.INF
	var fastest := 0.0
	var was := Vector2.INF
	var dry := -INF
	for frame in int(SECONDS / STEP):
		out.sea.time += STEP
		out.barge._process(STEP)
		out.deck.ease_to(true, false, STEP)
		if frame < 120:
			continue
		var eye := out.deck.camera_at()
		var seen: Vector2 = _on_screen(eye, out.barge.hull.global_transform * (DeckKit.console() * DeckKit.SCREEN_AT))
		lowest = lowest.min(seen)
		highest = highest.max(seen)
		if was != Vector2.INF:
			fastest = maxf(fastest, seen.distance_to(was) / STEP)
		was = seen
		var foot: Vector3 = out.barge.hull.global_transform * (DeckKit.SPOT + DeckKit.LINE_OUT)
		var water := out.sea.height(Vector2(foot.x, foot.z))
		dry = maxf(dry, foot.y + WinchDrop.UNDER - water)
	return {"moves": highest - lowest, "fastest": fastest, "dry": dry}

static func _on_screen(eye: Transform3D, p: Vector3) -> Vector2:
	var seen := eye.affine_inverse() * p
	return Vector2(seen.x, -seen.y) / -seen.z / tan(deg_to_rad(Zone.FOV) * 0.5) * FRAME.y * 0.5

func test_the_sonar_holds_still_enough_to_read_and_the_hook_stays_under() -> void:
	for at: Vector2 in [OPEN_SEA, WASHLINE]:
		var storm := _measure("storm", at)
		assert_float(storm.moves.y).override_failure_message("It moves %s px" % storm.moves).is_less(FRAME.y * 0.25)
		assert_float(storm.fastest).is_less(200.0)
		assert_float(storm.dry).override_failure_message("The hook is %.2f m out of the water" % storm.dry).is_less(-0.2)

func test_the_splash_is_on_the_water_and_not_where_the_deck_is() -> void:
	_measure("storm", OPEN_SEA)
	out.deck._process(STEP)
	var splash := out.deck.machine.water.global_position
	assert_float(splash.y).is_equal_approx(out.sea.height(Vector2(splash.x, splash.z)) + DeckWater.LIFT, 0.001)
