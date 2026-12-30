class_name SonarFace
extends Control
# What the deck's sonar shows: an echo sounder's picture, lit by each ping as it goes down and fading behind it

signal pinged

const FONT := preload("res://ui/fonts/IBMPlexMono-Regular.otf")
const SIZE := SonarView.PIXELS
const DARK := Color("170b04")
const AMBER := Color("ff8412")
const HOT := Color("ffc878")
const ROW := 0.082  # Metres between strokes
const PING := 2.4  # Seconds
const FADES_TO := 0.45
const FAINT := 0.15
const FLASH := 0.8  # Seconds from one flash of a gap that's too narrow to the next
const LIT_FOR := 0.5  # Of each
const POST := 14.0  # Pixels
const HEADER := SonarView.HEADER
const LINE := 5.0
const ARROW := Vector2(20, 26)  # Along and half across, in pixels
const ARROWS_FROM: Array[float] = [0.4, 1.0]  # Metres that would catch, for a second arrow and a third

var haul: SteerHaul
var contact: int
var time := 0.0
var jolt := 0.0  # 1 as something hits, then settling
var ahead: SteerHaul.Ahead  # The floor it's coming up to, if one's close
var sunk := 1.0  # The hook, 0 at the surface to 1 at the bed
var view := SonarView.new()
var is_calm := false  # Nothing flashes: what would is lit all along
var _strokes: Array[Vector4] = []  # From x, to x, height off the bed, and how dense, 0 to 1
var _floors: Array[PackedVector4Array] = []  # For each storey: from x, to x, height and how bright
var _bed: Array[PackedVector3Array] = []  # For each layer: x, how far below the bed's height, and length
var _specks: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 8
	for i in 60:
		_specks.append(Vector3(_rng.randf() * SIZE.x, _rng.randf() * SIZE.y, _rng.randf_range(6, 26)))
	_lay_the_bed()

func watch(next: SteerHaul, number: int) -> void:
	haul = next
	contact = number
	view = SonarView.new()
	var thing := haul.thing
	_strokes = echo_of(thing.density_at, thing.left - 0.05, thing.right + 0.05, thing.tall, _rng)
	_floors.clear()
	for i in haul.storeys.size():
		_floors.append(_sound_out(i))

# Knocks a hole in the echo
func dent(hard: float) -> void:
	jolt = maxf(jolt, hard)
	var reach := hard * 0.2
	var at := Vector2(_rng.randf_range(haul.thing.left, haul.thing.right), _rng.randf_range(0.1, haul.thing.balance.y * 1.8))
	var kept: Array[Vector4] = []
	for stroke in _strokes:
		if absf(stroke.z - at.y) < reach and stroke.x < at.x + reach and stroke.y > at.x - reach:
			if at.x - reach > stroke.x + 0.03:
				kept.append(Vector4(stroke.x, at.x - reach, stroke.z, stroke.w))
			if stroke.y > at.x + reach + 0.03:
				kept.append(Vector4(at.x + reach, stroke.y, stroke.z, stroke.w))
		else:
			kept.append(stroke)
	_strokes = kept

# The echo of a storey: broken strokes either side of a bright-edged gap
func _sound_out(i: int) -> PackedVector4Array:
	var storey := haul.storeys[i]
	var rows := PackedVector4Array()
	var y := storey.bottom + ROW * 0.5
	while y < storey.top:
		for side: float in [-1.0, 1.0]:
			var from := storey.left if side < 0.0 else storey.right
			var out := 0.0
			while absf(from + side * out) < SonarView.METRES * 0.5 + 0.2:
				var length := 0.16 if out == 0.0 else _rng.randf_range(0.25, 0.9)
				var ends := Vector2(from + side * out, from + side * (out + length))
				rows.append(Vector4(minf(ends.x, ends.y), maxf(ends.x, ends.y), y, 1.0 if out == 0.0 else _rng.randf_range(0.26, 0.42)))
				out += length + 0.05
		y += ROW
	_furnish(i, rows)
	return rows

# Far fainter than the floor, since nothing up here can be hit
func _furnish(i: int, rows: PackedVector4Array) -> void:
	var storey := haul.storeys[i]
	var ceiling := storey.top + SteerHaul.APART - SteerHaul.THICK
	var stair_side := -1.0 if i % 2 == 0 else 1.0
	var y := storey.top + ROW * 0.5
	while y < ceiling:
		var up := y - storey.top
		var pane := fposmod(up - 1.0, 2.6)
		for side: float in [-1.0, 1.0]:
			rows.append(_faint(side * 4.05, 0.13, y))
			if up > 1.0 and pane < 1.3:
				if pane < ROW or pane > 1.3 - ROW:
					rows.append(_faint(side * 3.1, 0.6, y))
				else:
					rows.append(_faint(side * 3.1 - 0.55, 0.05, y))
					rows.append(_faint(side * 3.1 + 0.55, 0.05, y))
		if i % 2 == 1 and up < 1.0:
			for post in 5:
				rows.append(_faint((storey.right + 0.2 + post * 0.35) if stair_side < 0.0 else (storey.left - 0.2 - post * 0.35), 0.03, y))
		y += ROW
	for step in 9:
		var x := storey.left + 0.25 + step * 0.24 if stair_side < 0.0 else storey.right - 0.25 - step * 0.24
		rows.append(_faint(x, 0.16, storey.bottom - 0.25 - step * 0.26))

static func _faint(middle: float, half: float, y: float) -> Vector4:
	return Vector4(middle - half, middle + half, y, FAINT)

func _process(delta: float) -> void:
	if floorf((time + delta) / PING) > floorf(time / PING):
		pinged.emit()
	time += delta
	jolt *= exp(-5.0 * delta)
	if haul != null:
		view.follow(haul, delta)
	queue_redraw()

func _lit(y: float) -> float:
	return lerpf(1.0, FADES_TO, pow(fposmod(time / PING - y / SIZE.y, 1.0), 0.6))

func _paint(strength: float) -> Color:
	return DARK.lerp(AMBER, minf(strength * 1.5, 1.0)).lerp(HOT, clampf(strength * 2.0 - 1.0, 0.0, 1.0))

static func _scale() -> float:
	return SIZE.x / SonarView.METRES

func _across(x: float) -> float:
	return SIZE.x * 0.5 + x * _scale()

func _down(height: float) -> float:
	return SIZE.y - (height - view.bottom) * _scale()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), DARK)
	if haul == null:
		return
	for speck in _specks:
		var at := Vector2(fposmod(speck.x + time * 5.0, SIZE.x), fposmod(speck.y + view.bottom * _scale(), SIZE.y))
		draw_line(at, at + Vector2(speck.z, 0), _paint(0.22 * _lit(at.y)), 5.0)
	if view.bottom < 0.2:
		_draw_bed()
	for i in haul.storeys.size():
		_draw_storey(i)
	_draw_ruler()
	_draw_thing()
	_draw_line()
	_point_the_way()
	var y := fposmod(time / PING, 1.0) * SIZE.y
	draw_rect(Rect2(0, y - 5, SIZE.x, 5), Color(AMBER, 0.55))
	draw_rect(Rect2(0, 0, SIZE.x, HEADER), DARK)
	draw_rect(Rect2(0, HEADER - 4, SIZE.x, 5), _paint(0.4))
	_mark_the_next_gap()
	_flash_the_gap()
	draw_string(FONT, Vector2(70, 70), "CONTACT %d" % contact, HORIZONTAL_ALIGNMENT_LEFT, -1, 58, _paint(0.62))
	draw_string(FONT, Vector2(0, 70), "%d M" % roundi((SteerHaul.DEEP - haul.lift) * sunk), HORIZONTAL_ALIGNMENT_RIGHT, SIZE.x - 70, 58, HOT)

# Where the next gap is, on the header's rule until the gap itself comes into view
func _mark_the_next_gap() -> void:
	var storey := view.next_above(haul)
	if storey == null:
		return
	var from := _across(storey.left)
	var to := _across(storey.right)
	draw_rect(Rect2(from, HEADER - 8, to - from, 12), HOT)
	for x: float in [from, to - 10]:
		draw_rect(Rect2(x, HEADER - 8, 10, 34), HOT)

# Which arrows sit under the next floor's gap, as where each is and which way it points
func arrows() -> Array[Dictionary]:
	var them: Array[Dictionary] = []
	if ahead == null or ahead.is_too_wide or haul.speed < GapSound.SINKS_FROM:
		return them
	var y := maxf(_down(ahead.storey.bottom), HEADER) + ARROW.y + 14.0
	var ends := Vector2(_across(ahead.storey.left), _across(ahead.storey.right))
	if ahead.is_steady:
		return [{"at": Vector2(ends.x + ARROW.y, y), "way": Vector2.UP}, {"at": Vector2(ends.y - ARROW.y, y), "way": Vector2.UP}]
	if ahead.is_lined_up:
		return them
	var from := ends.x if ahead.side < 0.0 else ends.y
	for i in 1 + ARROWS_FROM.filter(func(least: float) -> bool: return ahead.off >= least).size():
		them.append({"at": Vector2(from - ahead.side * i * ARROW.x * 1.5, y), "way": Vector2(-ahead.side, 0)})
	return them

func _point_the_way() -> void:
	for arrow in arrows():
		var tip: Vector2 = arrow.at + arrow.way * ARROW.x
		var across: Vector2 = arrow.way.orthogonal() * ARROW.y
		var bent := PackedVector2Array([arrow.at + across, tip, arrow.at - across])
		draw_polyline(bent, DARK, 20.0)
		draw_polyline(bent, HOT, 9.0)

func _lay_the_bed() -> void:
	const STEP := 24
	for layer in 7:
		var strokes := PackedVector3Array()
		for i in ceili(float(SIZE.x) / STEP) + 1:
			var x := i * STEP + (layer % 2) * 9.0
			var along := x * (1.0 + layer * 0.05)
			var length := float(STEP) + 2.0 if layer == 0 else STEP * (0.35 + 0.5 * absf(sin(x * 0.7 + layer * 2.0)))
			strokes.append(Vector3(x, sin(along * 0.011) * 7.0 + sin(along * 0.031 + 1.0) * 4.0 + layer * 22.0, length))
		_bed.append(strokes)

func _draw_bed() -> void:
	var bed := _down(0.0)
	for layer in _bed.size():
		var strength := 0.85 if layer == 0 else 0.42 - layer * 0.045
		for stroke in _bed[layer]:
			var y := bed + stroke.y
			if y < SIZE.y + 6.0:
				draw_line(Vector2(stroke.x, y), Vector2(stroke.x + stroke.z, y), _paint(strength * _lit(y)), 11.0 if layer == 0 else 8.0)

# The edges of a gap it'll never fit through as it hangs, while they're lit: a crossed-out post at each
func narrow_edges() -> Array[Vector2]:
	var them: Array[Vector2] = []
	if ahead == null or not ahead.is_too_wide:
		return them
	if is_calm or fposmod(time, FLASH) < FLASH * LIT_FOR:
		for x: float in [ahead.storey.left, ahead.storey.right]:
			them.append(Vector2(_across(x), maxf(_down(ahead.storey.top), HEADER)))
	return them

func _flash_the_gap() -> void:
	for edge in narrow_edges():
		var tall := SteerHaul.THICK * _scale()
		draw_rect(Rect2(edge.x - POST * 0.5, edge.y, POST, tall), HOT)
		for way: float in [-1.0, 1.0]:
			draw_line(edge + Vector2(-34, tall * 0.5 - way * 34), edge + Vector2(34, tall * 0.5 + way * 34), HOT, POST)

func _draw_storey(i: int) -> void:
	if _down(haul.storeys[i].top + SteerHaul.APART) > SIZE.y or _down(haul.storeys[i].bottom - 3.0) < HEADER:
		return
	var thick := ROW * _scale() * 0.74
	var height := INF
	var y := 0.0
	var lit := 0.0
	# Strokes at one height come together
	for row in _floors[i]:
		if row.z != height:
			height = row.z
			y = _down(height)
			lit = _lit(y)
		if y >= HEADER and y <= SIZE.y:
			draw_line(Vector2(_across(row.x), y), Vector2(_across(row.y), y), _paint(row.w * lit), thick)

func _draw_thing() -> void:
	var held := _hold_at()
	draw_set_transform(held, haul.tilt)
	var top := haul.thing.top_at(haul.hook) + SteerHaul.STROP
	for stroke in _strokes:
		if stroke.z < haul.thing.buried and haul.lift < 0.5:
			continue
		var from := Vector2(stroke.x - haul.hook, top - stroke.z) * _scale()
		var to := Vector2((stroke.y - haul.hook) * _scale(), from.y)
		var y := held.y + from.rotated(haul.tilt).y
		draw_line(from, to, _paint(lerpf(0.42, 1.0, stroke.w) * _lit(y)), ROW * _scale() * 0.74)
	if haul.hooked:
		for side: float in [-0.14, 0.14]:
			draw_line(Vector2(0, 0), Vector2(side, SteerHaul.STROP) * _scale(), HOT, LINE)
	draw_set_transform(Vector2.ZERO)

# Where the hook is on the screen
func _hold_at() -> Vector2:
	var shake := jolt * sin(time * 70.0) * 9.0
	return Vector2(_across(haul.across if haul.hooked else haul.hook) + shake, _down(haul.lift + haul.thing.top_at(haul.hook) + SteerHaul.STROP))

# The hook itself, which comes down from over the screen
func hook_at() -> Vector2:
	var at := _hold_at()
	if not haul.hooked:
		at.y -= 0.25 * _scale() + sin(time * 2.0) * 4.0
	return Vector2(at.x, lerpf(HEADER - 40.0, at.y, sunk))

func _draw_line() -> void:
	var at := hook_at()
	if not haul.hooked and sunk >= 1.0:
		var touches := _hold_at().y + SteerHaul.STROP * _scale() - 10.0
		var dash := at.y + 40.0
		while dash < touches - 20.0:
			draw_line(Vector2(at.x, dash), Vector2(at.x, dash + 9), _paint(0.6), 5.0)
			dash += 20.0
		draw_colored_polygon(PackedVector2Array([Vector2(at.x - 13, touches - 18), Vector2(at.x + 13, touches - 18), Vector2(at.x, touches)]), HOT)
	var reel := at.x - haul.across_speed * 0.16 * _scale()
	var line := PackedVector2Array()
	for i in 13:
		var share := i / 12.0
		var shiver := haul.hurt * 9.0 * haul.motor * sin(share * 19.0 + time * 60.0)
		line.append(Vector2(lerpf(reel, at.x, share) + sin(share * PI) * shiver, lerpf(HEADER, at.y - 24.0, share)))
	draw_polyline(line, HOT, LINE)
	draw_circle(at - Vector2(0, 17), 9, HOT, false, 5.0)
	draw_line(at - Vector2(0, 8), at + Vector2(0, 12), HOT, 8.0)
	draw_arc(at + Vector2(-14, 12), 14, 0, PI * 1.05, 14, HOT, 8.0)

func _draw_ruler() -> void:
	for i in 14:
		var height := (floorf(view.bottom * 2.0) + i) * 0.5
		var y := _down(height)
		if y > HEADER + 10.0:
			draw_line(Vector2(SIZE.x - (74 if fposmod(height, 1.0) == 0.0 else 58), y), Vector2(SIZE.x - 34, y), _paint(0.5), 6.0)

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
