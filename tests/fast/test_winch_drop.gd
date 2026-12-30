extends GameSuite
# Lowering the hook, before there's anything to steer

func _out_over_something(settled := true) -> NightOut:
	var out: NightOut = auto_free((load(NightOut.SCENE) as PackedScene).instantiate())
	add_child(out)
	var waited := 0
	while out.fx.is_busy() and settled and waited < 3000:
		waited += 1
		await get_tree().process_frame
	var at := out.night.lying[0].at
	out.barge.position = Vector3(at.x, 0, at.y)
	out._go_to_the_console()
	return out

func after_test() -> void:
	Input.action_release("act")
	Input.action_release("back")

func test_the_hook_goes_over_the_side_then_into_the_water_then_down_to_the_bed() -> void:
	var drop := WinchDrop.new()
	var happened: Array[StringName] = []
	var height := drop.height()
	var sunk := 0.0
	assert_float(height).is_equal(Rhoda.STOWED)
	for frame in 300:
		var event := drop.step(1.0 / 60.0)
		if event != &"":
			happened.append(event)
		assert_float(drop.height()).is_less_equal(height)
		assert_float(drop.sunk()).is_greater_equal(sunk)
		if drop.sunk() > 0.0:
			assert_bool(drop.is_wet()).is_true()
		height = drop.height()
		sunk = drop.sunk()
	assert_array(happened).is_equal([&"paying_out", &"wet", &"down"])
	assert_float(sunk).is_equal(1.0)

func test_it_never_keeps_you_waiting_long() -> void:
	assert_float(WinchDrop.TAKES).is_less_equal(2.6)

func test_the_arm_swings_the_line_out_over_the_side() -> void:
	var rhoda: Rhoda = auto_free(Rhoda.new(null))
	rhoda.dress({})
	var stowed := rhoda.part("line").position
	rhoda.swing(1.0)
	var over := rhoda.part("line").position
	assert_vector(over).is_equal_approx(DeckKit.HEAD + DeckKit.LINE_OUT, Vector3.ONE * 0.01)
	assert_float(stowed.x).is_less(over.x - 0.5)

func test_the_hook_stays_on_the_end_of_the_line() -> void:
	var rhoda: Rhoda = auto_free(Rhoda.new(null))
	rhoda.dress({})
	for height: float in [Rhoda.STOWED, 0.4, WinchDrop.UNDER]:
		rhoda.hang_the_line(height, Basis(Vector3.RIGHT, 0.1))
		var line := rhoda.part("line")
		assert_vector(rhoda.part("hook").position).is_equal_approx(line.transform * Vector3(0, -DeckKit.LINE_LONG, 0), Vector3.ONE * 0.001)

func test_nothing_can_be_hooked_till_its_down() -> void:
	var out := await _out_over_something()
	out._haul(0.1, true)
	assert_bool(out.night.current.haul.hooked).is_false()
	out.drop.skip()
	out._haul(0.1, true)
	assert_bool(out.night.current.haul.hooked).is_true()

func test_a_skips_it_without_grabbing_anything() -> void:
	var out := await _out_over_something()
	await get_tree().process_frame
	assert_array(out.hud.prompts.prompts).contains([["A", "Skip"]])
	Input.action_press("act")
	for frame in 5:
		await get_tree().process_frame
	assert_bool(out.drop.is_down()).is_true()
	assert_bool(out.night.current.haul.hooked).is_false()
	assert_array(out.hud.prompts.prompts).not_contains([["A", "Skip"]])

func test_b_leaves_while_its_still_going_down() -> void:
	var out := await _out_over_something()
	await get_tree().process_frame
	Input.action_press("back")
	for frame in 3:
		await get_tree().process_frame
	assert_int(out.night.stage).is_equal(HaulNight.Stage.SAILING)

func test_the_sonar_shows_the_hook_coming_down() -> void:
	var out := await _out_over_something()
	var face := out.deck.face
	face.sunk = 0.0
	var from := face.hook_at().y
	face.sunk = 1.0
	assert_float(from).is_less(SonarView.HEADER)
	assert_float(face.hook_at().y).is_greater(from + 100.0)
