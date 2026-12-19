extends Control
# Every face PortraitKit draws, in the dialogue box's film look on top and the relay's feed look below.
#   godot --path . res://tools/portrait_sheet.tscn -- --out=/tmp/portraits.png

const CELL := 150.0
var out_path := "/tmp/portraits.png"
var faces: Array = []

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
	faces = PortraitKit.CAST.keys()
	for archetype: String in FigureKit.ARCHETYPES:
		faces.append(PortraitKit.SILHOUETTE + archetype)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_capture.call_deferred()

func _colour(who: String) -> Color:
	for speaker: String in UiKit.SPEAKERS:
		if UiKit.SPEAKERS[speaker].get("portrait", "") == who:
			return UiKit.SPEAKERS[speaker].color
	return UiKit.PINK if who == "marta" else UiKit.DIM

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.INK)
	var per_row := 7
	for i in faces.size():
		var who: String = faces[i]
		@warning_ignore("integer_division")
		var row := i / per_row
		var at := Vector2(16 + (i % per_row) * (CELL + 24), 16 + row * (CELL * 2 + 40))
		for look: PortraitKit.Look in [PortraitKit.Look.FILM, PortraitKit.Look.FEED]:
			var rect := Rect2(at + Vector2(0, (CELL + 8) * look), Vector2(CELL, CELL))
			draw_rect(rect, UiKit.PANEL)
			PortraitKit.draw(self, PortraitKit.commands(who, look, _colour(who), rect, 1.0, false))

func _capture() -> void:
	for i in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_path)
	print("saved ", out_path)
	get_tree().quit()
