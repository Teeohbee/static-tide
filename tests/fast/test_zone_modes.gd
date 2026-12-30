extends GameSuite
# A zone's modes: one controller per mode, switched with exit and enter, fed the frame's input

# Remembers what the zone asked of it, standing in for a real mode
class RecordingMode extends ZoneMode:
	var calls: Array[String] = []

	func enter() -> void:
		calls.append("enter")

	func exit() -> void:
		calls.append("exit")

	func process(_delta: float, _input: WardInput) -> void:
		calls.append("process")

var home: Home

func before_test() -> void:
	super()
	home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)

func test_every_mode_home_uses_has_a_controller() -> void:
	for mode: Zone.Mode in [Zone.Mode.TITLE, Zone.Mode.OPEN, Zone.Mode.WALK, Zone.Mode.DIALOGUE, Zone.Mode.MENU, Zone.Mode.SIGNS, Zone.Mode.PASSAGE, Zone.Mode.DELIVERY]:
		assert_object(home.mode_controllers.get(mode)).override_failure_message("no controller for %s" % Zone.Mode.keys()[mode]).is_not_null()

func test_changing_mode_exits_the_old_controller_and_enters_the_new_one() -> void:
	var title_stand_in := RecordingMode.new(home)
	var menu_stand_in := RecordingMode.new(home)
	home.mode_controllers[Zone.Mode.TITLE] = title_stand_in
	home.mode_controllers[Zone.Mode.MENU] = menu_stand_in
	home._set_mode(Zone.Mode.MENU)
	assert_array(title_stand_in.calls).is_equal(["exit"])
	assert_array(menu_stand_in.calls).is_equal(["enter"])

func test_only_the_current_mode_handles_the_frame() -> void:
	var title_stand_in := RecordingMode.new(home)
	var walk_stand_in := RecordingMode.new(home)
	home.mode_controllers[Zone.Mode.TITLE] = title_stand_in
	home.mode_controllers[Zone.Mode.WALK] = walk_stand_in
	await await_idle_frame()
	await await_idle_frame()
	assert_array(title_stand_in.calls).contains(["process"])
	assert_array(walk_stand_in.calls).is_empty()

func test_act_counts_once_on_the_frame_it_goes_down() -> void:
	assert_bool(WardInput.for_frame(true, false).act_pressed).is_true()
	assert_bool(WardInput.for_frame(true, true).act_pressed).is_false()  # Held
	assert_bool(WardInput.for_frame(true, true).act_down).is_true()
	assert_bool(WardInput.for_frame(false, true).act_pressed).is_false()  # Let go

func test_sailing_and_walking_answer_a_lighter_touch_than_the_menus() -> void:
	Input.action_press("move_right", 0.2)
	var stick := WardInput.new().stick()
	Input.action_release("move_right")
	assert_float(stick.x).is_greater(0.0)
	assert_float(stick.y).is_equal(0.0)

func test_the_stick_curve_gives_fine_control_near_the_middle() -> void:
	assert_float(WardInput.shaped(Vector2(0.5, 0)).length()).is_equal_approx(0.33, 0.01)
	assert_vector(WardInput.shaped(Vector2(0, -1))).is_equal_approx(Vector2(0, -1), Vector2.ONE * 0.0001)
	assert_vector(WardInput.shaped(Vector2.ZERO)).is_equal(Vector2.ZERO)

func test_the_stick_curve_keeps_the_direction() -> void:
	var raw := Vector2(0.3, -0.4)
	assert_float(WardInput.shaped(raw).normalized().dot(raw.normalized())).is_equal_approx(1.0, 0.0001)

func test_the_stick_curve_never_goes_past_full() -> void:
	assert_float(WardInput.shaped(Vector2(1, 1)).length()).is_equal_approx(1.0, 0.0001)

func test_freeing_home_frees_its_map() -> void:
	var spare: Home = (load(Home.SCENE) as PackedScene).instantiate()
	add_child(spare)
	var map: WeakRef = weakref(spare.walk_map)
	spare.free()
	assert_object(map.get_ref()).is_null()
