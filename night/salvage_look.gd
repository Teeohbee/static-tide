class_name SalvageLook
extends RefCounted
# How a find looks on the line, from data/salvage_looks.json. Its weight and its sonar come from SalvageThing alone.
# In the find's own metres: x along it, y up from the bed, z towards you.

const PATH := "res://data/salvage_looks.json"
const Role := WardPalette.Role
const LAMPS := {"steady": 0.03, "failing": 0.804, "dead": 0.96}  # Where the neon shader looks for each
const ROUND_SIDES := 20
const TUBE_SIDES := 8
const WIRE_SIDES := 4
const RING_STEPS := 16

static var _looks := {}

static func of(thing_name: String) -> Array:
	if _looks.is_empty():
		_looks = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _looks.get(thing_name, [])

# `from` is the point on the find that lands on the kit's origin; `is_missed` if somebody wants it back
static func draw(kit: WardKit, shapes: Array, from: Vector2, size: float, is_missed := false) -> void:
	var foot := from.y * size * (-1.0 if is_missed else 1.0)
	for shape: Dictionary in shapes:
		_draw_one(kit, shape, from, size, 1.0, foot)
		if shape.get("both", false):
			_draw_one(kit, shape, from, size, -1.0, foot)

static func _draw_one(kit: WardKit, shape: Dictionary, from: Vector2, size: float, side: float, foot: float) -> void:
	var is_lit: bool = shape.get("lit", false)
	var role := Role.NEON if is_lit else Role.SALVAGE
	var options := {"exact": true, "sides": int(shape.get("sides", TUBE_SIDES))}
	options.random = LAMPS[shape.get("lamp", "steady")] if is_lit else foot
	var place := func(p: Array) -> Vector3:
		return Vector3(float(p[0]) - from.x, float(p[1]) - from.y, float(p[2]) * side) * size
	match shape.shape:
		"slab":
			kit.start(shape.colour, role, options)
			var outline := PackedVector2Array()
			for p in outline_of(shape):
				outline.append((p - from) * size)
			_slab(kit, outline, float(shape.z) * side * size, float(shape.half) * size, float(shape.bevel) * size)
		"tube":
			kit.tube(place.call(shape.a), place.call(shape.b), float(shape.r) * size, float(shape.get("r2", shape.r)) * size, shape.colour, role, options)
		"ball":
			kit.ball(place.call(shape.at), Vector3(shape.r[0], shape.r[1], shape.r[2]) * size, shape.colour, role, options)
		"wire":
			_wire(kit, shape.points.map(place), float(shape.r) * size, shape.colour, role, options)
		"ring":
			var points := []
			var steps := RING_STEPS
			for i in steps + 1:
				var angle := lerpf(shape.get("start", 0.0), shape.get("end", TAU), float(i) / steps)
				points.append(place.call([shape.at[0] + cos(angle) * shape.radius, shape.at[1] + sin(angle) * shape.radius, shape.at[2]]))
			_wire(kit, points, float(shape.r) * size, shape.colour, role, options)
		"text":
			_text(kit, shape, place.call(shape.at), size, side, role, options)

static func outline_of(shape: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if shape.has("radius"):
		for i in int(shape.get("sides", ROUND_SIDES)):
			out.append(Vector2(shape.at[0], shape.at[1]) + Vector2.from_angle(TAU * i / int(shape.get("sides", ROUND_SIDES))) * float(shape.radius))
		return out
	var corners := PackedVector2Array()
	if shape.has("points"):
		for p: Array in shape.points:
			corners.append(Vector2(p[0], p[1]))
	else:
		corners = SalvageThing.outline_of({"shape": "box", "at": shape.at, "size": shape.size, "turn": shape.get("turn", 0.0)})
	return _rounded(corners, maxf(shape.round, shape.bevel * 1.2) if shape.has("round") else 0.0)

static func _rounded(corners: PackedVector2Array, radius: float) -> PackedVector2Array:
	if radius <= 0.0:
		return corners
	var out := PackedVector2Array()
	for i in corners.size():
		var p := corners[i]
		var back := corners[i - 1] - p
		var on := corners[(i + 1) % corners.size()] - p
		var cut := minf(radius, minf(back.length(), on.length()) * 0.48)
		var a := p + back.normalized() * cut
		var b := p + on.normalized() * cut
		for t: float in [0.0, 0.5, 1.0]:
			out.append(a.lerp(p, t).lerp(p.lerp(b, t), t))
	return out

# A flat shape with thickness, its edges cut back so they catch the light
static func _slab(kit: WardKit, shape: PackedVector2Array, z: float, half: float, bevel: float) -> void:
	if Geometry2D.is_polygon_clockwise(shape):
		shape.reverse()
	bevel = minf(bevel, half * 0.9)
	var count := shape.size()
	var inner := _inset(shape, bevel)
	while Geometry2D.triangulate_polygon(inner).is_empty() and bevel > 0.0:
		bevel = bevel * 0.7 if bevel > 0.004 else 0.0
		inner = _inset(shape, bevel)
	for i in count:
		var j := (i + 1) % count
		var a := shape[i]
		var b := shape[j]
		var flat := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		kit.quad(kit.vertex(Vector3(a.x, a.y, z - half + bevel), flat, 0, 0), kit.vertex(Vector3(b.x, b.y, z - half + bevel), flat, 1, 0),
			kit.vertex(Vector3(b.x, b.y, z + half - bevel), flat, 1, 1), kit.vertex(Vector3(a.x, a.y, z + half - bevel), flat, 0, 1))
		if bevel <= 0.0:
			continue
		for side: float in [-1.0, 1.0]:
			var tilted := (flat + Vector3(0, 0, side)).normalized()
			kit.quad(kit.vertex(Vector3(a.x, a.y, z + side * (half - bevel)), tilted, 0, 0), kit.vertex(Vector3(b.x, b.y, z + side * (half - bevel)), tilted, 1, 0),
				kit.vertex(Vector3(inner[j].x, inner[j].y, z + side * half), tilted, 1, 1), kit.vertex(Vector3(inner[i].x, inner[i].y, z + side * half), tilted, 0, 1))
	var corners := Geometry2D.triangulate_polygon(inner)
	for side: float in [-1.0, 1.0]:
		var rim: Array[int] = []
		for p in inner:
			rim.append(kit.vertex(Vector3(p.x, p.y, z + side * half), Vector3(0, 0, side), p.x, p.y))
		for i in range(0, corners.size(), 3):
			kit.triangle(rim[corners[i]], rim[corners[i + 1]], rim[corners[i + 2]])

static func _inset(shape: PackedVector2Array, by: float) -> PackedVector2Array:
	var inner := PackedVector2Array()
	for i in shape.size():
		var before := (shape[i] - shape[i - 1]).normalized()
		var after := (shape[(i + 1) % shape.size()] - shape[i]).normalized()
		inner.append(shape[i] - Vector2(before.y + after.y, -before.x - after.x).normalized() * by)
	return inner

static func _wire(kit: WardKit, points: Array, radius: float, paint: String, role: int, options: Dictionary) -> void:
	kit.start(paint, role, options)
	var run := {"exact": true, "keep": true, "open": true, "sides": WIRE_SIDES}
	for i in points.size() - 1:
		kit.tube(points[i], points[i + 1], radius, radius, paint, role, run)

# Reads the right way round from either side. `at` is the middle of the word
static func _text(kit: WardKit, shape: Dictionary, middle: Vector3, size: float, side: float, role: int, options: Dictionary) -> void:
	var words: String = shape.text
	var k := float(shape.high) * size / 6.0
	var step := k * 5.4
	var from := -(step * (words.length() - 1) + 4.0 * k) * 0.5
	for i in words.length():
		for stroke: Array in WardGlyphs.STROKES.get(words[i], []):
			var points := []
			for j in range(0, stroke.size(), 2):
				points.append(middle + Vector3((from + i * step + float(stroke[j]) * k) * side, (float(stroke[j + 1]) - 3.0) * k, 0))
			_wire(kit, points, float(shape.r) * size, shape.colour, role, options)
