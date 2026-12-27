class_name SeaGrowth
extends RefCounted
# Barnacles and weed on a find, as more shapes for its look. The same find always grows the same.

const SHELLS := ["#b9ad8d", "#9c9178", "#c9bd9c"]
const WEEDS := ["#86b84a", "#a3c455", "#5fa066"]
const CLEAR_OF_LIGHT := 0.1
const TRIES := 30

static func on(look: Array, thing: SalvageThing, is_missed: bool) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(thing.name)
	var bodies: Array[Dictionary] = []
	var lights: Array[Rect2] = []
	for shape: Dictionary in look:
		if shape.get("lit", false):
			lights.append_array(_glare(shape))
		elif shape.shape in ["slab", "tube", "ball"]:
			bodies.append({"shape": shape, "around": _bounds(shape), "outline": SalvageLook.outline_of(shape) if shape.shape == "slab" else PackedVector2Array()})
	var grown := []
	for side: float in [1.0, -1.0]:
		for i in 1 if is_missed else 3:
			_shells(grown, bodies, lights, thing, side, rng)
		for i in 1 if is_missed else 2:
			_weed(grown, bodies, lights, thing, side, rng)
	return grown

static func _shells(grown: Array, bodies: Array[Dictionary], lights: Array[Rect2], thing: SalvageThing, side: float, rng: RandomNumberGenerator) -> void:
	var middle := _somewhere(bodies, lights, thing, side, rng, 0.7)
	if middle.z == 0.0:
		return
	for i in rng.randi_range(3, 5):
		var at := Vector2(middle.x, middle.y) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.04, 0.14)
		var out := _face(bodies, at, side)
		if out == 0.0 or _is_by_a_light(lights, at):
			continue
		var wide := rng.randf_range(0.035, 0.065)
		grown.append({"shape": "tube", "a": [at.x, at.y, out - side * 0.01], "b": [at.x, at.y, out + side * wide * 0.8], "r": wide, "r2": wide * 0.45, "sides": 6,
			"colour": SHELLS[rng.randi() % SHELLS.size()]})

static func _weed(grown: Array, bodies: Array[Dictionary], lights: Array[Rect2], thing: SalvageThing, side: float, rng: RandomNumberGenerator) -> void:
	var top := _somewhere(bodies, lights, thing, side, rng, 0.3)
	if top.z == 0.0:
		return
	var drift := rng.randf_range(-0.04, 0.04)
	for strand in 3:
		var at := Vector3(top.x + strand * 0.06, top.y, top.z + side * 0.015)
		var paint: String = WEEDS[rng.randi() % WEEDS.size()]
		var lengths := 2 + (strand * 2 + 1) % 4
		for i in lengths:
			var on_down := at + Vector3(drift + (0.035 if (i + strand) % 2 else -0.035), -rng.randf_range(0.1, 0.15), side * 0.01)
			grown.append({"shape": "tube", "a": [at.x, at.y, at.z], "b": [on_down.x, on_down.y, on_down.z], "sides": 5, "colour": paint,
				"r": lerpf(0.045, 0.012, float(i) / lengths), "r2": lerpf(0.045, 0.012, float(i + 1) / lengths)})
			at = on_down

# A bare spot on this side of it, in the lowest `share` of its height. No depth if there's nowhere to grow
static func _somewhere(bodies: Array[Dictionary], lights: Array[Rect2], thing: SalvageThing, side: float, rng: RandomNumberGenerator, share: float) -> Vector3:
	for i in TRIES:
		var at := Vector2(rng.randf_range(thing.left, thing.right), rng.randf_range(0.0, thing.tall * share))
		var out := _face(bodies, at, side)
		if out != 0.0 and not _is_by_a_light(lights, at):
			return Vector3(at.x, at.y, out)
	return Vector3.ZERO

static func _is_by_a_light(lights: Array[Rect2], at: Vector2) -> bool:
	return lights.any(func(light: Rect2) -> bool: return light.has_point(at))

# How far out the find comes at this point, or 0 where there's nothing
static func _face(bodies: Array[Dictionary], at: Vector2, side: float) -> float:
	var out := 0.0
	for body in bodies:
		if not (body.around as Rect2).has_point(at):
			continue
		var shape: Dictionary = body.shape
		var middle := 0.0
		var half := 0.0
		match shape.shape:
			"slab":
				if Geometry2D.is_point_in_polygon(at, body.outline):
					middle = shape.z
					half = shape.half
			"tube":
				var a := Vector2(shape.a[0], shape.a[1])
				var b := Vector2(shape.b[0], shape.b[1])
				var near := Geometry2D.get_closest_point_to_segment(at, a, b)
				var along := a.distance_to(near) / maxf(a.distance_to(b), 0.001)
				var wide := lerpf(shape.r, shape.get("r2", shape.r), along) * cos(PI / float(shape.get("sides", SalvageLook.TUBE_SIDES)))
				if a.is_equal_approx(b):
					middle = (float(shape.a[2]) + float(shape.b[2])) / 2.0
					half = absf(float(shape.a[2]) - float(shape.b[2])) / 2.0 if at.distance_to(a) < wide else 0.0
				elif a.distance_to(b) > wide or is_equal_approx(a.x, b.x) or is_equal_approx(a.y, b.y):  # Not a tilted dish
					middle = lerpf(shape.a[2], shape.b[2], along)
					half = _rise(at.distance_to(near) / wide) * wide
			"ball":
				middle = shape.at[2]
				half = _rise(Vector2((at.x - float(shape.at[0])) / float(shape.r[0]), (at.y - float(shape.at[1])) / float(shape.r[1])).length()) * float(shape.r[2])
		if half <= 0.0:
			continue
		var reach := middle * side + half
		if shape.get("both", false):
			reach = maxf(reach, -middle * side + half)
		out = maxf(out, reach)
	return out * side

static func _rise(off: float) -> float:
	return sqrt(1.0 - off * off) if off < 0.85 else 0.0

# Where nothing should cover this light: along a bent tube, not all it goes round
static func _glare(shape: Dictionary) -> Array[Rect2]:
	var path := PackedVector2Array()
	if shape.shape == "wire":
		for p: Array in shape.points:
			path.append(Vector2(p[0], p[1]))
	elif shape.shape == "ring":
		for i in SalvageLook.RING_STEPS + 1:
			path.append(Vector2(shape.at[0], shape.at[1]) + Vector2.from_angle(TAU * i / SalvageLook.RING_STEPS) * float(shape.radius))
	if path.is_empty():
		return [_bounds(shape).grow(CLEAR_OF_LIGHT)]
	var along: Array[Rect2] = []
	for i in path.size() - 1:
		along.append(Rect2(path[i], Vector2.ZERO).expand(path[i + 1]).grow(CLEAR_OF_LIGHT))
	return along

static func _bounds(shape: Dictionary) -> Rect2:
	match shape.shape:
		"tube":
			var wide := maxf(shape.r, shape.get("r2", shape.r))
			var a := Vector2(shape.a[0], shape.a[1])
			var b := Vector2(shape.b[0], shape.b[1])
			var across := (b - a).normalized().abs() if not a.is_equal_approx(b) else Vector2.ONE
			return Rect2(a, Vector2.ZERO).expand(b).grow_individual(across.y * wide, across.x * wide, across.y * wide, across.x * wide)
		"ball":
			return Rect2(float(shape.at[0]) - float(shape.r[0]), float(shape.at[1]) - float(shape.r[1]), float(shape.r[0]) * 2.0, float(shape.r[1]) * 2.0)
		"text":
			return Rect2(shape.at[0], shape.at[1], 0, 0).grow_individual(float(shape.high) * 0.45 * String(shape.text).length(), float(shape.high) * 0.5,
				float(shape.high) * 0.45 * String(shape.text).length(), float(shape.high) * 0.5)
	var outline := SalvageLook.outline_of(shape)
	var around := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		around = around.expand(p)
	return around
