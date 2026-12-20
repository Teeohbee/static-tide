extends GdUnitTestSuite

const PREVIEW := preload("res://lookdev/n64/n64_preview.tscn")

func test_resolution_and_dither_are_independent_after_window_resize() -> void:
	var window := Window.new()
	window.size = Vector2i(1280, 800)
	add_child(auto_free(window))
	var preview := PREVIEW.instantiate()
	window.add_child(preview)
	await get_tree().process_frame

	var world := preview.find_children("*", "SubViewport", false, false)[0] as SubViewport
	var camera := world.get_camera_3d()
	var framing := camera.global_transform
	var fov := camera.fov
	var dither := world.find_children("*", "ColorRect", true, false)[0] as ColorRect
	assert_bool(world.size == Vector2i(320, 240)).is_true()
	assert_bool(dither.visible).is_false()

	var toggle_dither := InputEventKey.new()
	toggle_dither.keycode = KEY_D
	toggle_dither.pressed = true
	window.push_input(toggle_dither)
	var toggle_resolution := InputEventAction.new()
	toggle_resolution.action = &"act"
	toggle_resolution.pressed = true
	window.push_input(toggle_resolution)
	assert_bool(world.size == Vector2i(1064, 798)).is_true()
	assert_bool(dither.visible).is_true()

	window.size = Vector2i(1000, 600)
	await get_tree().process_frame
	assert_bool(world.size == Vector2i(800, 600)).is_true()
	assert_object(world.get_camera_3d()).is_same(camera)
	assert_bool(camera.global_transform.is_equal_approx(framing)).is_true()
	assert_float(camera.fov).is_equal(fov)
	assert_bool(dither.visible).is_true()

	window.push_input(toggle_resolution)
	assert_bool(world.size == Vector2i(320, 240)).is_true()
	assert_bool(dither.visible).is_true()
