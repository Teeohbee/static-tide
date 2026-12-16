class_name RecordingCanvas
extends RefCounted
# Stands in for a CanvasItem in tests: notes what kind of draw call each one was

var calls: Array[String] = []

func draw_colored_polygon(_points: PackedVector2Array, _color: Color, _uvs := PackedVector2Array(), _texture: Texture2D = null) -> void:
	calls.append("polygon")

func draw_polyline(_points: PackedVector2Array, _color: Color, _width := -1.0, _antialiased := false) -> void:
	calls.append("polyline")
