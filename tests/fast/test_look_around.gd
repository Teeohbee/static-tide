extends GameSuite
# The right stick turns the camera in every mode the player has their hands on.

const DT := 1.0 / 60.0

var home: Home
var rig: CameraRig

func before_test() -> void:
	super()
	home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home.set_process(false)
	home._start_game(true)
	for frame in 60:
		await get_tree().process_frame
	rig = home.camera_rig

func after_test() -> void:
	for action: String in ["look_left", "look_right", "look_up", "look_down", "move_up"]:
		Input.action_release(action)

func _hold(action: String, seconds: float) -> void:
	Input.action_press(action)
	_frames(seconds)
	Input.action_release(action)

func _frames(seconds: float) -> void:
	for frame in roundi(seconds / DT):
		home._look_around(WardInput.new(), DT)
		rig.update(DT, home.camera_shot())

func _looking() -> Vector3:
	return -home.camera.global_basis.z

func test_on_foot_the_stick_turns_and_tilts_the_camera() -> void:
	home.snap_camera()
	var facing := rig.yaw
	_hold("look_left", 0.4)
	assert_float(rig.yaw).is_greater(facing + 0.5)
	var level := _looking().y
	_hold("look_up", 0.4)
	assert_float(_looking().y).is_greater(level + 0.1)

func test_talking_the_stick_only_leans_the_shot_and_it_eases_back() -> void:
	home.walking.talk_on_foot("bo")
	_frames(3.0)
	var framed := _looking()
	_hold("look_right", 3.0)
	assert_float(framed.angle_to(_looking())).is_between(0.15, CameraRig.GLANCE.x + 0.02)
	_frames(3.0)
	assert_float(framed.angle_to(_looking())).is_less(0.01)

func test_invert_y_swaps_up_and_down() -> void:
	_hold("look_up", 0.1)
	assert_float(rig.tilt).is_less(0.0)
	home.snap_camera()
	home.settings.invert_y = true
	_hold("look_up", 0.1)
	assert_float(rig.tilt).is_greater(0.0)

func test_the_stick_is_left_alone_in_a_menu() -> void:
	home.open_menu(PauseMenu.new(home))
	var facing := rig.yaw
	_hold("look_right", 0.5)
	assert_float(rig.yaw).is_equal(facing)

func _press_in_the_walk(action: String) -> void:
	var walking: WalkMode = home.mode_controllers[Zone.Mode.WALK]
	walking.process(DT, WardInput.for_frame(false, false).with_buffered([action] as Array[String]))

func test_pressing_the_right_stick_ashore_looks_out_of_the_fishers_eyes_and_back() -> void:
	home.snap_camera()
	_press_in_the_walk("first_person")
	assert_vector(home.camera.global_position).is_equal_approx(home.walker.global_position + HomeCamera.EYES, Vector3.ONE * 0.001)
	assert_bool(home.walker.body.visible).is_false()
	_press_in_the_walk("first_person")
	assert_float(home.camera.global_position.distance_to(home.walker.global_position + HomeCamera.EYES)).is_greater(1.0)
	assert_bool(home.walker.body.visible).is_true()

func test_in_first_person_the_fisher_stands_still_and_faces_where_they_looked_after() -> void:
	_press_in_the_walk("first_person")
	var stood := home.walker.position
	Input.action_press("move_up")
	for frame in 30:
		_press_in_the_walk("")
		home.walker._process(DT)
	assert_vector(home.walker.position).is_equal(stood)
	_hold("look_left", 0.5)
	_press_in_the_walk("")
	var looked := rig.yaw
	_press_in_the_walk("back")
	assert_float(home.walker.heading).is_equal_approx(looked, 0.001)

func test_leaving_the_walk_ends_first_person() -> void:
	_press_in_the_walk("first_person")
	home.open_menu(PauseMenu.new(home))
	assert_bool(home.walker.body.visible).is_true()
	assert_int(home.camera_shot()).is_equal(CameraRig.Shot.WALK)
