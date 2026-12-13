extends GameSuite
# The ward's modes: one controller per mode, switched with exit and enter, fed the frame's input.

# Remembers what the ward asked of it, standing in for a real mode
class RecordingMode extends WardMode:
	var calls: Array[String] = []

	func enter() -> void:
		calls.append("enter")

	func exit() -> void:
		calls.append("exit")

	func process(_delta: float, _input: WardInput) -> void:
		calls.append("process")

var ward: Ward

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)

func test_every_mode_has_a_controller() -> void:
	for mode_name in Ward.Mode:
		var controller: WardMode = ward.mode_controllers.get(Ward.Mode[mode_name])
		assert_object(controller).override_failure_message("no controller for %s" % mode_name).is_not_null()

func test_changing_mode_exits_the_old_controller_and_enters_the_new_one() -> void:
	var title_stand_in := RecordingMode.new(ward)
	var log_stand_in := RecordingMode.new(ward)
	ward.mode_controllers[Ward.Mode.TITLE] = title_stand_in
	ward.mode_controllers[Ward.Mode.LOG] = log_stand_in
	ward._set_mode(Ward.Mode.LOG)
	assert_array(title_stand_in.calls).is_equal(["exit"])
	assert_array(log_stand_in.calls).is_equal(["enter"])

func test_only_the_current_mode_handles_the_frame() -> void:
	var title_stand_in := RecordingMode.new(ward)
	var roam_stand_in := RecordingMode.new(ward)
	ward.mode_controllers[Ward.Mode.TITLE] = title_stand_in
	ward.mode_controllers[Ward.Mode.ROAM] = roam_stand_in
	await await_idle_frame()
	await await_idle_frame()
	assert_array(title_stand_in.calls).contains(["process"])
	assert_array(roam_stand_in.calls).is_empty()

func test_act_counts_once_on_the_frame_it_goes_down() -> void:
	assert_bool(WardInput.for_frame(true, false).act_pressed).is_true()
	assert_bool(WardInput.for_frame(true, true).act_pressed).is_false()  # Held
	assert_bool(WardInput.for_frame(true, true).act_down).is_true()
	assert_bool(WardInput.for_frame(false, true).act_pressed).is_false()  # Let go
