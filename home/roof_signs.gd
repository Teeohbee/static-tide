class_name RoofSigns
extends Node3D
# The neon signs Hex has mended, each in its own place on the roof. Built round its middle, facing +z.

const Role := WardPalette.Role
const EXACT := {"exact": true}
const TUBE := 0.026
const COMES_ON := 0.04  # Before any other lamp, as dusk falls
const SIZES := {"neon_moon": 0.95, "neon_cat": 0.72, "neon_peach": 0.62, "neon_swallow": 0.95, "neon_bath": 0.62, "open_sign": 0.44}

var _signs := {}  # id -> [its frame, its tubes lit, its tubes dead]

func _init() -> void:
	name = "RoofSigns"

func shown() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_signs.keys())
	return ids

# True if anything came or went
func show_only(ids: Array[String]) -> bool:
	var changed := false
	for id: String in RooftopPlan.SIGNS:
		if (id in ids) == _signs.has(id):
			continue
		changed = true
		if id in ids:
			_hang(id)
		else:
			for piece: Node3D in _signs[id]:
				piece.free()
			_signs.erase(id)
	return changed

func light(id: String, on: bool) -> void:
	(_signs[id][1] as Node3D).visible = on
	(_signs[id][2] as Node3D).visible = not on

func is_lit(id: String) -> bool:
	return _signs.has(id) and (_signs[id][1] as Node3D).visible

func _hang(id: String) -> void:
	var made: Array[Node3D] = []
	for draw: Callable in [_frame.bind(id), _tubes.bind(id, WardKit.Tube.STEADY), _tubes.bind(id, WardKit.Tube.DEAD)]:
		var kit := WardKit.new(17)
		draw.call(kit)
		var part := Node3D.new()
		part.position = RooftopPlan.SIGNS[id][0]
		part.rotation.y = RooftopPlan.SIGNS[id][1]
		for piece in kit.to_pieces(WardLook.SURFACE):
			part.add_child(piece)
		add_child(part)
		made.append(part)
	_signs[id] = made
	light(id, true)

static func _tubes(b: WardKit, id: String, state: WardKit.Tube) -> void:
	var size: float = SIZES[id]
	var first := ""
	for tube: Dictionary in Treasures.record(id).tubes:
		var points: Array[Vector3] = []
		for p: Array in tube.points:
			points.append(Vector3(p[0] * size, p[1] * size, 0.07))
		b.neon(points, TUBE, tube.colour, COMES_ON, state)
		first = tube.colour if first == "" else first
	if state == WardKit.Tube.STEADY:
		b.glow(Vector3(0, 0, 0.7), first, 0.55 + size * 0.6, COMES_ON)

# Its board, and whatever holds it up
static func _frame(b: WardKit, id: String) -> void:
	var size: float = SIZES[id]
	match id:
		"neon_moon":
			_round_board(b, 1.1 * size)
			b.tube(Vector3(0, -1.1 * size, -0.05), Vector3(0, -3.1, -0.05), 0.05, 0.06, "steel", Role.METAL, EXACT)
			for side: float in [-0.9, 0.9]:
				b.tube(Vector3(0, -1.3, -0.05), Vector3(side, -3.1, -0.05), 0.025, 0.025, "steel", Role.METAL, EXACT)
		"neon_cat":
			_board(b, Vector2(2.05, 2.15) * size, Vector2(0.14 * size, 0))
			_legs(b, 0.5, -1.05 * size, -1.05)
		"neon_peach":
			_board(b, Vector2(2.1, 2.2) * size, Vector2.ZERO)
			_legs(b, 0.35, -1.1 * size, -1.75)
		"neon_swallow":
			for y: float in [-0.35, 0.35]:
				b.box(Vector3(0, y, 0.0), Vector3(2.0 * size, 0.06, 0.05), "steel", Role.METAL, EXACT)
			for x: float in [-0.55, 0.0, 0.55]:
				b.box(Vector3(x, 0, -0.04), Vector3(0.05, 1.9 * size, 0.04), "steel", Role.METAL, EXACT)
			for y: float in [-0.35, 0.35]:
				b.box(Vector3(0, y, -0.2), Vector3(0.09, 0.09, 0.32), "rust", Role.METAL, EXACT)
		"neon_bath":
			_board(b, Vector2(2.25, 2.0) * size, Vector2(0, 0.04))
			_legs(b, 0.45, -0.95 * size, -1.35)
		"open_sign":
			_board(b, Vector2(2.75, 1.0) * size, Vector2.ZERO)
			for x: float in [-0.45, 0.45]:
				b.tube(Vector3(x, 0.2, -0.02), Vector3(x, 0.62, -0.02), 0.012, 0.012, "steel", Role.METAL, EXACT)

static func _board(b: WardKit, size: Vector2, middle: Vector2) -> void:
	b.box(Vector3(middle.x, middle.y, 0), Vector3(size.x, size.y, 0.05), "nboard", Role.TANK, EXACT)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(middle.x, middle.y + side * size.y / 2.0, 0.01), Vector3(size.x + 0.06, 0.05, 0.09), "wood2", Role.WOOD, EXACT)
		b.box(Vector3(middle.x + side * size.x / 2.0, middle.y, 0.01), Vector3(0.05, size.y, 0.09), "wood2", Role.WOOD, EXACT)

static func _round_board(b: WardKit, radius: float) -> void:
	b.tube(Vector3(0, 0, -0.025), Vector3(0, 0, 0.02), radius, radius, "nboard", Role.TANK, {"sides": 24, "exact": true})
	HomeProps.ring(b, Vector3.ZERO, radius, 0.035, "wood2", true, Role.WOOD, 24)

# Two posts from the board's foot down to what it stands on
static func _legs(b: WardKit, apart: float, from: float, to: float) -> void:
	for side: float in [-apart, apart]:
		b.box(Vector3(side, (from + to) / 2.0, -0.05), Vector3(0.07, from - to + 0.3, 0.07), "wood2", Role.WOOD, EXACT)
