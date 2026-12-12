@tool
class_name CutPanelStyle
extends StyleBox
# A hard-edged panel: dark glass with two corners cut off, a hairline edge, accent brackets on the cut corners
# and a faint scanline texture, drawn with no textures at all.

@export var fill := Color(0.035, 0.035, 0.06, 0.9)
@export var accent := Color(0.25, 0.91, 1.0)
@export var cut := 14.0
@export var scanlines := true

func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var rs := RenderingServer
	var c := minf(cut, minf(rect.size.x, rect.size.y) * 0.3)
	var p := rect.position
	var e := rect.end
	var pts := PackedVector2Array([
		Vector2(p.x + c, p.y), Vector2(e.x, p.y), Vector2(e.x, e.y - c),
		Vector2(e.x - c, e.y), Vector2(p.x, e.y), Vector2(p.x, p.y + c),
	])
	rs.canvas_item_add_polygon(to_canvas_item, pts, PackedColorArray([fill]))
	if scanlines:
		var line := Color(1, 1, 1, 0.025)
		var y := p.y + 3.0
		while y < e.y - 2.0:
			rs.canvas_item_add_line(to_canvas_item, Vector2(p.x + 2, y), Vector2(e.x - 2, y), line, 1.0)
			y += 4.0
	var edge := Color(accent.r, accent.g, accent.b, 0.35)
	var outline := pts.duplicate()
	outline.append(pts[0])
	rs.canvas_item_add_polyline(to_canvas_item, outline, PackedColorArray([edge]), 1.0, true)
	# Brackets on the two cut corners, and a short tick on the others
	var a := accent
	var arm := 26.0
	rs.canvas_item_add_polyline(to_canvas_item, PackedVector2Array([Vector2(p.x, p.y + c + arm), Vector2(p.x, p.y + c), Vector2(p.x + c, p.y), Vector2(p.x + c + arm, p.y)]), PackedColorArray([a]), 3.0, true)
	rs.canvas_item_add_polyline(to_canvas_item, PackedVector2Array([Vector2(e.x, e.y - c - arm), Vector2(e.x, e.y - c), Vector2(e.x - c, e.y), Vector2(e.x - c - arm, e.y)]), PackedColorArray([a]), 3.0, true)
	rs.canvas_item_add_line(to_canvas_item, Vector2(e.x - 10, p.y), Vector2(e.x, p.y), a, 3.0)
	rs.canvas_item_add_line(to_canvas_item, Vector2(p.x, e.y), Vector2(p.x + 10, e.y), a, 3.0)
