class_name Shots
extends RefCounted
# How every shot tool takes a still: drawn even while macOS isn't drawing a covered window, and logged with what the
# view cost. tools/render.sh reads the STILL lines to check each picture, and ALL DONE to know the tool got to the end.

static func take(view: Viewport, path: String) -> void:
	for lap in 2:  # The mirror and the sonar are drawn a frame behind
		draw()
	view.get_texture().get_image().save_png(path)
	report(view, path)

static func draw(seconds := 0.0) -> void:
	RenderingServer.force_draw(false, seconds)

static func report(view: Viewport, path: String) -> void:
	var size := view.get_texture().get_size()
	print("STILL %dx%d %s triangles=%d draws=%d %s" % [size.x, size.y, "window" if view is Window else "own", triangles(), draws(), path])

static func triangles() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))

static func draws() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

static func finish(tree: SceneTree, code := 0) -> void:
	print("ALL DONE" if code == 0 else "FAILED")
	tree.quit(code)

static func first_day_of(weather: String) -> int:
	for day in range(2, 200):
		if Calendar.weather(day) == weather:
			return day
	return 2
