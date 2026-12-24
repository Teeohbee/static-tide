class_name SonarFace
extends Control
# What the deck's sonar shows: an echo sounder's picture, lit by each ping as it goes down and fading behind it

const FONT := preload("res://terminal/fonts/IBMPlexMono-Regular.otf")
const SIZE := Vector2i(960, 720)
const DARK := Color("170b04")
const AMBER := Color("ff8412")
const HOT := Color("ffc878")
const METRES := 5.8  # Across the screen
const BED := 0.80  # Share of the way down
const ROW := 0.082  # Metres between strokes
const PING := 2.4  # Seconds
const FADES_TO := 0.28

var strokes: Array[Vector4] = []  # From x, to x, height off the bed, and how dense, 0 to 1
var top_at := Callable()  # Height of the thing at x
var hook := 0.7
var hook_over := 1.75
var depth := 40.0
var contact := 1
var time := 0.0
var _specks: Array[Vector3] = []

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 46:
		_specks.append(Vector3(rng.randf() * SIZE.x, rng.randf_range(0.16, BED - 0.04) * SIZE.y, rng.randf_range(6, 26)))

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _lit(y: float) -> float:
	return lerpf(1.0, FADES_TO, pow(fposmod(time / PING - y / SIZE.y, 1.0), 0.6))

func _paint(strength: float) -> Color:
	return DARK.lerp(AMBER, minf(strength * 1.5, 1.0)).lerp(HOT, clampf(strength * 2.0 - 1.0, 0.0, 1.0))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), DARK)
	for speck in _specks:
		var x := fposmod(speck.x + time * 5.0, SIZE.x)
		draw_line(Vector2(x, speck.y), Vector2(x + speck.z, speck.y), _paint(0.22 * _lit(speck.y)), 5.0)
	_draw_bed()
	_draw_thing()
	_draw_hook()
	_draw_ruler()
	var y := fposmod(time / PING, 1.0) * SIZE.y
	draw_rect(Rect2(0, y - 5, SIZE.x, 5), Color(AMBER, 0.55))
	draw_rect(Rect2(0, 0, SIZE.x, 92), DARK)
	draw_rect(Rect2(0, 88, SIZE.x, 5), _paint(0.4))
	draw_string(FONT, Vector2(70, 70), "CONTACT %d" % contact, HORIZONTAL_ALIGNMENT_LEFT, -1, 58, _paint(0.62))
	draw_string(FONT, Vector2(0, 70), "%d M" % roundi(depth), HORIZONTAL_ALIGNMENT_RIGHT, SIZE.x - 70, 58, HOT)

func _bed_at(x: float) -> float:
	return SIZE.y * BED + sin(x * 0.011) * 7.0 + sin(x * 0.031 + 1.0) * 4.0

func _draw_bed() -> void:
	const STEP := 24
	for layer in 7:
		for i in ceili(float(SIZE.x) / STEP) + 1:
			var x := i * STEP + (layer % 2) * 9.0
			var y := _bed_at(x * (1.0 + layer * 0.05)) + layer * 22.0
			var strength := 0.85 if layer == 0 else 0.42 - layer * 0.045
			var length := float(STEP) + 2.0 if layer == 0 else STEP * (0.35 + 0.5 * absf(sin(x * 0.7 + layer * 2.0)))
			draw_line(Vector2(x, y), Vector2(x + length, y), _paint(strength * _lit(y)), 11.0 if layer == 0 else 8.0)

func _draw_thing() -> void:
	var m := SIZE.x / METRES
	for stroke in strokes:
		var y := _bed_at(SIZE.x * 0.5) - stroke.z * m
		draw_line(Vector2(SIZE.x * 0.5 + stroke.x * m, y), Vector2(SIZE.x * 0.5 + stroke.y * m, y), _paint(lerpf(0.34, 1.0, stroke.w) * _lit(y)), ROW * m * 0.74)

func _draw_hook() -> void:
	var m := SIZE.x / METRES
	var x := SIZE.x * 0.5 + hook * m
	var y := _bed_at(SIZE.x * 0.5) - hook_over * m
	draw_line(Vector2(x, 92), Vector2(x, y - 34), HOT, 6.0)
	draw_circle(Vector2(x, y - 26), 11, HOT, false, 6.0)
	draw_line(Vector2(x, y - 16), Vector2(x, y + 8), HOT, 9.0)
	draw_arc(Vector2(x - 17, y + 8), 17, 0, PI * 1.05, 16, HOT, 9.0)
	var touches: float = _bed_at(SIZE.x * 0.5) - (top_at.call(hook) if top_at.is_valid() else 0.0) * m - 12.0
	var at := y + 44
	while at < touches - 22:
		draw_line(Vector2(x, at), Vector2(x, at + 10), _paint(0.6), 5.0)
		at += 22
	draw_colored_polygon(PackedVector2Array([Vector2(x - 13, touches - 18), Vector2(x + 13, touches - 18), Vector2(x, touches)]), HOT)

func _draw_ruler() -> void:
	var m := SIZE.x / METRES
	for i in 8:
		var y := SIZE.y * BED - i * m * 0.5
		if y < 110:
			break
		var long := i % 2 == 0
		draw_line(Vector2(SIZE.x - (74 if long else 58), y), Vector2(SIZE.x - 34, y), _paint(0.5), 6.0)

# The strokes a thing sends back. at(x, y) is its density there, 0 outside it.
static func echo_of(at: Callable, from: float, to: float, tall: float, rng: RandomNumberGenerator) -> Array[Vector4]:
	const STEP := 0.05
	var out: Array[Vector4] = []
	var y := ROW * 0.5
	while y < tall:
		var started := INF
		var dense := 0.0
		var x := from
		while x <= to + STEP:
			var here: float = at.call(x, y) if x <= to else 0.0
			if started < INF and (absf(here - dense) > 0.2 or rng.randf() < 0.05):
				var ragged := rng.randf_range(-0.05, 0.05)
				out.append(Vector4(started + ragged, x - 0.02 + ragged, y, clampf(dense + rng.randf_range(-0.1, 0.1), 0.05, 1.0)))
				started = INF
			if started == INF and here > 0.0:
				started = x
				dense = here
			x += STEP
		y += ROW
	return out
