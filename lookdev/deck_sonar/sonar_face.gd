class_name SonarFace
extends Control
# What the deck's sonar shows

const FONT := preload("res://terminal/fonts/IBMPlexMono-Regular.otf")
const SIZE := Vector2i(640, 480)
const TINTS := {"amber": Color("ffa63c"), "cyan": Color("2fe0d0")}
const METRES := 6.4  # Across the screen
const CELL := 0.15
const BED := 0.86  # Share of the way down

var tint := "amber"
var cells: Array[Vector3] = []  # x, height off the bed, and how dense, 0 to 1
var hook := 0.7
var hook_over := 1.5
var depth := 40.0
var time := 0.0

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _draw() -> void:
	var paint: Color = TINTS[tint]
	var m := SIZE.x / METRES
	var bed := SIZE.y * BED
	draw_rect(Rect2(Vector2.ZERO, SIZE), paint.darkened(0.93))
	for i in 7:
		draw_line(Vector2(i * m, 0), Vector2(i * m, SIZE.y), paint.darkened(0.78), 2.0)
	for i in 5:
		draw_line(Vector2(0, bed - i * m), Vector2(SIZE.x, bed - i * m), paint.darkened(0.78), 2.0)
	for cell in cells:
		var at := Vector2(SIZE.x * 0.5 + cell.x * m, bed - (cell.y + CELL) * m)
		draw_rect(Rect2(at, Vector2.ONE * CELL * m * 0.88), paint.darkened(0.62).lerp(paint.lightened(0.55), cell.z))
	draw_rect(Rect2(0, bed, SIZE.x, SIZE.y - bed), paint.darkened(0.7))
	var x := SIZE.x * 0.5 + hook * m
	var y := bed - hook_over * m
	draw_line(Vector2(x, 0), Vector2(x, y), Color.WHITE, 5.0)
	draw_arc(Vector2(x, y + 14), 14, -PI / 2.0, PI * 0.8, 14, Color.WHITE, 5.0)
	draw_string(FONT, Vector2(18, 50), "%d m" % roundi(depth), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, paint.lightened(0.4))
	var sweep := fposmod(time / 1.5, 1.0) * SIZE.y
	draw_rect(Rect2(0, sweep - 40, SIZE.x, 40), Color(paint, 0.10))
