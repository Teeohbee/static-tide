class_name FishKit
extends RefCounted
# Fish as faceted, flat-shaded sculptures, by the same hand as the people (FigureKit): a six-sided loft for the
# body, thin panels for the tail and fins, lit by the figure shader so the facets read. Each kind's look comes
# from its "shape" in data/fish.json, one set of numbers per species:
#   length  metres, nose to tail tip, for an ordinary one of its kind
#   depth   the body's height as a share of its length
#   tail    fork, round or whip
#   fins    none, spines (a row along the back) or sails (one tall dorsal)
#   glow    none, stripe (a lit line down each flank) or lure (a lit bulb on a stalk over the head)
# Built nose along +x with the body centred on the origin, so callers turn and scale it. Used by the catch lift,
# a jumper's jump and the tank on the barge.

const TAILS := ["fork", "round", "whip"]
const FINS := ["none", "spines", "sails"]
const GLOWS := ["none", "stripe", "lure"]
const SIDES := 6
const GLOW_ENERGY := 1.4
const KOI_BODY := Color(0.62, 0.82, 1.0, 0.2)  # Alpha is brightness: more than this and they bloom to white
const KOI_FIN := Color(0.4, 0.65, 1.0, 0.12)
const KOI_PATCH := Color(1.0, 0.45, 0.2, 0.22)
# The body's outline, nose to tail root: [x along a unit-long fish, height as a share of the deepest point]
const PROFILE := [[0.5, 0.1], [0.38, 0.58], [0.2, 0.95], [-0.02, 1.0], [-0.22, 0.72], [-0.38, 0.3], [-0.42, 0.2]]
const WIDTH := 0.5  # How thick the body is, as a share of its height: fish are flat-sided
const TAIL_ROOT := -0.42

static func shape(fish: Dictionary) -> Dictionary:
	return fish.get("shape", {})

# What's wrong with a fish's shape, if anything
static func shape_errors(fish: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var id: String = fish.get("id", "?")
	var s := shape(fish)
	if s.is_empty():
		errors.append("%s: no shape" % id)
		return errors
	if float(s.get("length", 0.0)) <= 0.0:
		errors.append("%s: length should be above zero" % id)
	if not float(s.get("depth", 0.0)) > 0.04 or float(s.get("depth", 0.0)) > 1.0:
		errors.append("%s: depth should be a share of the length" % id)
	for key: Array in [["tail", TAILS], ["fins", FINS], ["glow", GLOWS]]:
		if not s.get(key[0], "") in key[1]:
			errors.append("%s: %s '%s' isn't one of %s" % [id, key[0], s.get(key[0], ""), key[1]])
	return errors

static func colour(fish: Dictionary) -> Color:
	var c: Array = fish.get("color", [0.6, 0.7, 0.8])
	return Color(c[0], c[1], c[2])

# The fish as a node: "Body" in the figure shader, and "Glow" for its lit parts if it has any. length_metres
# scales it; left out, it's the kind's ordinary length.
static func make(fish: Dictionary, length_metres := -1.0) -> Node3D:
	var node := Node3D.new()
	node.name = "Fish"
	var body := ProcMesh.Merger.new()
	var glow := ProcMesh.Merger.new()
	var s := shape(fish)
	var length := length_metres if length_metres > 0.0 else float(s.get("length", 0.3))
	emit(body, glow, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * length), Vector3.ZERO), fish)
	body.commit(node, "Body")
	glow.commit(node, "Glow", false)
	return node

# A koi to look down on: a broad back, fanned fins and a flat tail, all faintly lit, nose along +x like the rest
static func make_koi_from_above(length_metres: float) -> Node3D:
	var node := Node3D.new()
	node.name = "Koi"
	var glow := ProcMesh.Merger.new()
	var mat := FigureKit.glow_material()
	var xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * length_metres), Vector3.ZERO)
	var rings := []
	for point: Array in PROFILE:
		rings.append([Vector3(point[0], 0, 0), 0.15 * float(point[1]), 0.06 * float(point[1])])
	glow.add(FigureKit.loft(rings, SIDES, PI * 0.5, true, true, Vector3.UP), xf, mat, KOI_BODY)
	var flat := xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		glow.add(panel(PackedVector3Array([Vector3(0.24, side * 0.12, 0), Vector3(0.1, side * 0.34, 0),
			Vector3(0.0, side * 0.3, 0), Vector3(0.1, side * 0.12, 0)]), 0.008), flat, mat, KOI_FIN)
		glow.add(panel(PackedVector3Array([Vector3(TAIL_ROOT + 0.04, 0, 0), Vector3(-0.62, side * 0.2, 0),
			Vector3(-0.76, side * 0.17, 0), Vector3(-0.6, side * 0.03, 0)]), 0.008), flat, mat, KOI_FIN)
	for patch: Array in [[0.3, 0.05, 0.1], [0.02, -0.03, 0.14], [-0.24, 0.02, 0.07]]:
		var x: float = patch[0]
		var z: float = patch[1]
		var r: float = patch[2]
		glow.add(panel(PackedVector3Array([Vector3(x + r, z, 0), Vector3(x + r * 0.3, z + r * 0.55, 0), Vector3(x - r * 0.8, z + r * 0.4, 0),
			Vector3(x - r, z - r * 0.2, 0), Vector3(x + r * 0.2, z - r * 0.6, 0)]), 0.008),
			xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.062, 0)), mat, KOI_PATCH)
	glow.commit(node, "Glow", false)
	return node

# Adds the fish, a unit long, placed by xf, to two mergers: the body and its glow
static func emit(m: ProcMesh.Merger, g: ProcMesh.Merger, xf: Transform3D, fish: Dictionary) -> void:
	var s := shape(fish)
	var depth: float = s.get("depth", 0.3)
	var skin := colour(fish)
	var dark := skin.darkened(0.35)
	var mat := FigureKit.banded_material()
	var glow_mat := FigureKit.glow_material()
	var rings := []
	for point: Array in PROFILE:
		var half := depth * 0.5 * float(point[1])
		rings.append([Vector3(point[0], 0, 0), half * WIDTH, half])
	m.add(FigureKit.loft(rings, SIDES, PI * 0.5, true, true, Vector3.UP), xf, mat, skin)
	# The eye: a dark facet each side, just behind the nose
	for side: float in [-1.0, 1.0]:
		var eye := Vector3(0.36, depth * 0.12, side * depth * 0.5 * 0.55 * WIDTH)
		m.add(FigureKit.block(eye, Vector3(0.035, 0.035, 0.012)), xf, mat, Color(0.03, 0.03, 0.05))
	_tail(m, xf, mat, dark, depth, s.get("tail", "fork"))
	_fins(m, xf, mat, dark, depth, s.get("fins", "none"))
	_glow(m, g, xf, mat, glow_mat, skin, depth, s.get("glow", "none"))

static func _tail(m: ProcMesh.Merger, xf: Transform3D, mat: Material, c: Color, depth: float, tail: String) -> void:
	var root := Vector3(TAIL_ROOT, 0, 0)
	match tail:
		"round":
			m.add(panel(PackedVector3Array([root + Vector3(0, depth * 0.1, 0), root + Vector3(-0.1, depth * 0.42, 0),
				root + Vector3(-0.2, depth * 0.3, 0), root + Vector3(-0.22, 0, 0), root + Vector3(-0.2, -depth * 0.3, 0),
				root + Vector3(-0.1, -depth * 0.42, 0), root + Vector3(0, -depth * 0.1, 0)]), 0.012), xf, mat, c)
		"whip":
			m.add(FigureKit.loft([[root, depth * 0.06, depth * 0.08], [root + Vector3(-0.25, 0, 0), depth * 0.03, depth * 0.04],
				[root + Vector3(-0.55, 0.02, 0), 0.004, 0.004]], 4, PI * 0.25, false, true, Vector3.UP), xf, mat, c)
		_:
			for sign: float in [1.0, -1.0]:
				m.add(panel(PackedVector3Array([root + Vector3(0.02, sign * depth * 0.05, 0),
					root + Vector3(-0.2, sign * depth * 0.62, 0), root + Vector3(-0.13, sign * depth * 0.12, 0)]), 0.012), xf, mat, c)

static func _fins(m: ProcMesh.Merger, xf: Transform3D, mat: Material, c: Color, depth: float, fins: String) -> void:
	var back := depth * 0.48
	match fins:
		"spines":
			for i in 4:
				var x := 0.14 - i * 0.12
				m.add(panel(PackedVector3Array([Vector3(x + 0.04, back * 0.9, 0), Vector3(x - 0.02, back + depth * 0.32, 0),
					Vector3(x - 0.06, back * 0.85, 0)]), 0.008), xf, mat, c)
		"sails":
			m.add(panel(PackedVector3Array([Vector3(0.2, back * 0.9, 0), Vector3(0.05, back + depth * 0.95, 0),
				Vector3(-0.2, back + depth * 0.7, 0), Vector3(-0.3, back * 0.6, 0)]), 0.01), xf, mat, c)
		_:
			m.add(panel(PackedVector3Array([Vector3(0.05, back * 0.95, 0), Vector3(-0.08, back + depth * 0.22, 0),
				Vector3(-0.16, back * 0.8, 0)]), 0.01), xf, mat, c)

static func _glow(m: ProcMesh.Merger, g: ProcMesh.Merger, xf: Transform3D, mat: Material, glow_mat: Material, skin: Color,
		depth: float, glow: String) -> void:
	var lit := Color(skin.r, skin.g, skin.b, GLOW_ENERGY)
	match glow:
		"stripe":
			for side: float in [-1.0, 1.0]:
				g.add(FigureKit.block(Vector3(-0.02, 0, side * depth * 0.5 * WIDTH * 0.92), Vector3(depth * 0.07, 0.6, 0.012),
					Basis(Vector3.FORWARD, PI * 0.5)), xf, glow_mat, lit)
		"lure":
			var stalk_top := Vector3(0.52, depth * 0.75, 0)
			m.add(FigureKit.loft([[Vector3(0.3, depth * 0.42, 0), 0.008, 0.008], [Vector3(0.45, depth * 0.8, 0), 0.006, 0.006],
				[stalk_top, 0.005, 0.005]], 4, PI * 0.25, false, false, Vector3.FORWARD), xf, mat, skin.darkened(0.4))
			g.add(FigureKit.loft([[stalk_top + Vector3(0, -0.03, 0), 0.0, 0.0], [stalk_top, 0.03, 0.03],
				[stalk_top + Vector3(0, 0.035, 0), 0.0, 0.0]], 6, 0.0, false, false, Vector3.FORWARD), xf, glow_mat, lit)

# A flat polygon in the xy plane (a fan from its first point), thickness thick across z, faceted on both faces
static func panel(points: PackedVector3Array, thickness: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var half := Vector3(0, 0, thickness * 0.5)
	for i in range(1, points.size() - 1):
		for side: float in [1.0, -1.0]:
			var offset: Vector3 = half * side
			FigureKit._tri(v, nm, points[0] + offset, points[i] + offset, points[i + 1] + offset, Vector3(0, 0, side))
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var out := ((a + b) * 0.5 - _centre(points)).normalized()
		FigureKit._tri(v, nm, a + half, b + half, b - half, out)
		FigureKit._tri(v, nm, a + half, b - half, a - half, out)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nm
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func _centre(points: PackedVector3Array) -> Vector3:
	var total := Vector3.ZERO
	for p in points:
		total += p
	return total / points.size()
