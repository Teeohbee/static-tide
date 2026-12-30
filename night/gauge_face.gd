class_name GaugeFace
extends Control
# A needle dial on the sonar's case

const SIZE := Vector2i(256, 256)
const SWEEP := Vector2(-1.9, 1.9)  # Radians round from straight up, clear of the name
const NAME_SIZE := 52
const BOLD: Array[Vector2] = [Vector2(-1.5, -1), Vector2(1.5, -1), Vector2(-1.5, 1), Vector2(1.5, 1)]  # Else its strokes fade as she rocks
const NAME_ROOM := 158.0  # Between the rims, where the name sits
const PAPER := Color("e8cf98")
const INK := Color("2a1c17")
const RED := Color("b8321f")

var title := ""
var red := Vector2(1.0, 1.0)  # From and to
var share := 0.0
var _shown := 0.0
var _time := 0.0

func _process(delta: float) -> void:
	_time += delta
	_shown = lerpf(_shown, share + 0.012 * sin(_time * 7.3) * sin(_time * 1.9), 1.0 - exp(-5.0 * delta))
	queue_redraw()

func _draw() -> void:
	var middle := Vector2(SIZE) * 0.5
	draw_circle(middle, 126, INK)
	draw_circle(middle, 114, PAPER.darkened(0.12))
	if red.y > red.x:
		draw_arc(middle, 88, _angle(red.x), _angle(red.y), 24, RED, 22.0)
	for i in 9:
		var out := Vector2.from_angle(_angle(i / 8.0))
		draw_line(middle + out * (74 if i % 2 == 0 else 86), middle + out * 102, INK, 10.0 if i % 2 == 0 else 6.0)
	var wide := SonarFace.FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x
	var squeeze := minf(1.0, NAME_ROOM / wide)
	draw_set_transform(Vector2(middle.x - wide * squeeze * 0.5, 206), 0.0, Vector2(squeeze, 1.0))
	for off: Vector2 in BOLD:
		draw_string(SonarFace.FONT, off, title, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, INK)
	draw_set_transform(Vector2.ZERO)
	var needle := Vector2.from_angle(_angle(_shown))
	draw_line(middle - needle * 20, middle + needle * 92, RED.darkened(0.25), 13.0)
	draw_circle(middle, 20, INK)

static func _angle(at: float) -> float:
	return lerpf(SWEEP.x, SWEEP.y, at) - PI / 2.0
