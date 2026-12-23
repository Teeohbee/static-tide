extends GameSuite
# The right stick turns the camera in every mode the player has their hands on.

const DT := 1.0 / 60.0

var ward: Ward
var rig: CameraRig

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward.set_process(false)
	ward._start_game(true)
	for frame in 60:
		await get_tree().process_frame
	ward._set_mode(Ward.Mode.ROAM)
	rig = ward.camera_rig

func after_test() -> void:
	for action: String in ["look_left", "look_right", "look_up", "look_down"]:
		Input.action_release(action)

func _hold(action: String, seconds: float) -> void:
	Input.action_press(action)
	_frames(seconds)
	Input.action_release(action)

func _frames(seconds: float) -> void:
	for frame in roundi(seconds / DT):
		ward._look_around(WardInput.new(), DT)
		rig.update(DT, ward.camera_shot())

func _looking() -> Vector3:
	return -ward.camera.global_basis.z

func test_afloat_the_stick_turns_and_raises_the_camera() -> void:
	ward.snap_camera()
	var ahead := _looking()
	_hold("look_right", 0.6)
	assert_float(ahead.signed_angle_to(_looking(), Vector3.UP)).is_less(-0.5)
	ward.snap_camera()
	_hold("look_down", 0.6)
	assert_float(_looking().y).is_less(ahead.y - 0.2)

func test_afloat_the_view_stays_put_at_rest_and_goes_back_astern_under_way() -> void:
	_hold("look_right", 0.6)
	var turned := rig.swing
	_frames(4.0)
	assert_float(rig.swing).is_equal(turned)
	ward.barge.velocity = ward.barge.forward() * 3.0
	_frames(6.0)
	assert_float(rig.swing).is_equal_approx(0.0, 0.02)

func test_on_foot_the_stick_turns_and_tilts_the_camera() -> void:
	ward.shore.go("jetty")
	ward.snap_camera()
	var facing := rig.yaw
	_hold("look_left", 0.4)
	assert_float(rig.yaw).is_greater(facing + 0.5)
	var level := _looking().y
	_hold("look_up", 0.4)
	assert_float(_looking().y).is_greater(level + 0.1)

func test_fishing_the_stick_only_leans_the_shot_and_it_eases_back() -> void:
	ward._set_mode(Ward.Mode.FISH)
	_frames(3.0)
	var framed := _looking()
	_hold("look_right", 3.0)
	assert_float(framed.angle_to(_looking())).is_between(0.15, CameraRig.GLANCE.x + 0.02)
	_frames(3.0)
	assert_float(framed.angle_to(_looking())).is_less(0.01)

func test_invert_y_swaps_up_and_down() -> void:
	_hold("look_up", 0.1)
	assert_float(rig.tilt).is_less(0.0)
	ward.snap_camera()
	ward.settings.invert_y = true
	_hold("look_up", 0.1)
	assert_float(rig.tilt).is_greater(0.0)

func test_the_stick_is_left_alone_in_a_menu() -> void:
	ward._set_mode(Ward.Mode.MENU)
	_hold("look_right", 0.5)
	assert_float(rig.swing).is_equal(0.0)
