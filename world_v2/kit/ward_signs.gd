class_name WardSigns
extends RefCounted
# The ward's neon and lamps. Every sign has a job.

const Role := WardPalette.Role
const Tube := WardKit.Tube

static func build(b: WardKit) -> void:
	_tea(b)
	_fix(b)
	_soup(b)
	_fuel(b)
	_washing_line(b)
	_nurse(b)
	_lighthouse_o(b)
	_rooms(b)
	for buoy: Array in WardPlan.BUOYS:
		channel_buoy(b, Vector3(buoy[0].x, 0, buoy[0].y), buoy[1])
	_festoon(b, WardPlan.face_a(3), WardPlan.face_a(13.6), Vector3(2.5, 4.7, 1.1), 4.6, 0.35, ["nred", "namber", "npink", "ncream", "njade"])
	_festoon(b, WardPlan.face_b(1.5), WardPlan.face_b(12.6), Vector3(-2.4, 7.6, 0.9), 7.5, 0.4, ["ncream", "npink", "namber", "njade", "nred"])
	b.add_on(_festoon_poles.bind(b))

# The strings of lights are tied to poles on the galleries' rails
static func _festoon_poles(b: WardKit) -> void:
	for end: Array in [[WardPlan.face_a(3), Vector3(2.5, 4.7, 1.1), WardPlan.GALLERY_A_Y], [WardPlan.face_a(13.6), Vector3(2.5, 4.6, 1.1), WardPlan.GALLERY_A_Y],
			[WardPlan.face_b(1.5), Vector3(-2.4, 7.6, 0.9), WardPlan.GALLERY_B_Y], [WardPlan.face_b(12.6), Vector3(-2.4, 7.5, 0.9), WardPlan.GALLERY_B_Y]]:
		var top := Vector3(end[0].x + end[1].x, end[1].y, end[0].y + end[1].z)
		b.tube(Vector3(top.x, end[2] - 0.15, top.z), top + Vector3(0, 0.12, 0), 0.04, 0.035, "wood2", Role.WOOD)

# An arm from a tower's wall out to a sign
static func _arm(b: WardKit, wall: Vector2, y: float, to: Vector3) -> void:
	b.tube(Vector3(wall.x, y, wall.y), to, 0.04, 0.04, "rust")

static func _post(b: WardKit, x: float, y0: float, y1: float, z: float) -> void:
	b.tube(Vector3(x, y0, z), Vector3(x, y1, z), 0.05, 0.05, "rust")

static func _tea(b: WardKit) -> void:
	var p := WardPlan.face_a(8.4)
	var x := p.x + 1.5
	var z := p.y + 1.3
	b.box(Vector3(x + 0.36, 10.95, z - 0.12), Vector3(1.15, 3.1, 0.12), "nboard", Role.WOOD)
	_post(b, x - 0.3, 9.2, 12.7, z - 0.15)
	b.neon_text("TEA", Vector3(x, 11.5, z), 0.8, "nred", {"stack": true, "failing": [2], "comes_on": 0.12, "radius": 0.05})
	for stroke: Array in [[0, 0.5, 0.08, 0, 0.72, 0, 0.8, 0.5], [0.8, 0.42, 1.05, 0.36, 1.05, 0.2, 0.76, 0.14],
			[0.25, 0.66, 0.15, 0.82, 0.28, 0.98], [0.52, 0.66, 0.42, 0.82, 0.55, 0.98]]:
		var cup: Array[Vector3] = []
		for i in range(0, stroke.size(), 2):
			cup.append(Vector3(x - 0.05 + float(stroke[i]), 12.72 + float(stroke[i + 1]), z))
		b.neon(cup, 0.04, "ncream", 0.16)
	b.glow(Vector3(x + 0.4, 13.1, z + 0.5), "ncream", 0.5, 0.16)
	b.add_on(func() -> void:
		b.box(Vector3(x + 0.42, 13.05, z - 0.1), Vector3(0.09, 1.3, 0.07), "steel", Role.METAL)
		b.box(Vector3(x + 0.42, 12.72, z - 0.07), Vector3(0.7, 0.06, 0.07), "steel", Role.METAL)
		b.box(Vector3(x + 0.35, 13.42, z - 0.07), Vector3(0.45, 0.06, 0.07), "steel", Role.METAL)
		for y: float in [9.8, 12.3]:
			_arm(b, WardPlan.face_a(8.0), y, Vector3(x - 0.1, y, z - 0.15)))

static func _fix(b: WardKit) -> void:
	var p := WardPlan.face_b(7.4)
	var x := p.x - 3.0
	var z := p.y + 2.6
	b.box(Vector3(x + 0.46, 11.9, z - 0.12), Vector3(1.4, 3.5, 0.12), "nboard", Role.WOOD)
	_post(b, x + 1.5, 10, 14, z - 0.15)
	for y: float in [13.2, 10.6]:
		b.tube(Vector3(x + 1.5, y, z - 0.15), Vector3(p.x, y, p.y), 0.04, 0.04, "rust")
	b.neon_text("FIX", Vector3(x, 12.5, z), 0.94, "namber", {"stack": true, "comes_on": 0.2, "radius": 0.055})
	b.neon([Vector3(x + 0.05, 9.95, z), Vector3(x + 0.87, 9.95, z), Vector3(x + 0.46, 9.5, z), Vector3(x + 0.05, 9.95, z)], 0.05, "nred", 0.2)
	b.add_on(func() -> void:
		for y: float in [13.2, 10.6]:
			b.box(Vector3(x + 0.8, y, z - 0.21), Vector3(1.55, 0.09, 0.09), "rust", Role.METAL)
		b.box(Vector3(x + 0.46, 9.95, z - 0.07), Vector3(0.95, 0.07, 0.07), "steel", Role.METAL)
		b.box(Vector3(x + 0.46, 10.1, z - 0.1), Vector3(0.08, 0.36, 0.08), "steel", Role.METAL))

static func _soup(b: WardKit) -> void:
	var p := WardPlan.face_b(10.6)
	var x := p.x - 2.9
	var z := p.y + 1.6
	var bowl: Array[Vector3] = []
	for i in 9:
		var a := PI * (1.0 + i / 8.0)
		bowl.append(Vector3(x + cos(a) * 0.62, 6.7 + sin(a) * 0.5, z))
	bowl.append(Vector3(x - 0.62, 6.7, z))
	b.neon(bowl, 0.05, "npink", 0.1)
	for e: float in [-0.25, 0.05, 0.35]:
		b.neon([Vector3(x + e, 6.85, z), Vector3(x + e + 0.08, 7.05, z), Vector3(x + e - 0.05, 7.22, z), Vector3(x + e + 0.06, 7.42, z)],
			0.036, "ncream", 0.1, Tube.FAILING if e > 0.3 else Tube.STEADY)
	b.glow(Vector3(x, 6.8, z + 0.6), "npink", 1.1, 0.1)
	b.add_on(func() -> void:
		b.box(Vector3(x, 6.7, z - 0.07), Vector3(1.3, 0.07, 0.07), "steel", Role.METAL)
		for e: float in [-0.25, 0.05, 0.35]:
			b.box(Vector3(x + e + 0.02, 7.05, z - 0.06), Vector3(0.05, 0.75, 0.05), "steel", Role.METAL)
		_arm(b, WardPlan.face_b(11.2), 6.72, Vector3(x + 0.6, 6.7, z - 0.07)))

static func _fuel(b: WardKit) -> void:
	b.push(-3.4, 0, -0.9)
	_post(b, -1.5, 0.4, 3.6, -0.1)
	_post(b, 1, 0.4, 3.6, -0.1)
	b.box(Vector3(-0.25, 3.12, -0.1), Vector3(2.9, 0.92, 0.08), "nboard", Role.WOOD)
	b.neon_text("FUEL", Vector3(-1.52, 2.8, 0), 0.66, "njade", {"comes_on": 0.05, "failing": [1]})
	b.neon([Vector3(0.95, 3.42, 0), Vector3(1.02, 2.86, 0)], 0.035, "namber", 0.05)
	b.neon([Vector3(0.78, 3.06, 0), Vector3(1.02, 2.82, 0), Vector3(1.2, 3.08, 0)], 0.035, "namber", 0.05)
	b.pop()

static func _washing_line(b: WardKit) -> void:
	var at := Vector3(2.0, 6.92, -2.02)
	b.neon_text("LINE", at, 0.98, "nsalv", {"radius": 0.062, "slick": true, "dead": [3], "comes_on": 0.3, "gap": 0.9})
	for i in 4:
		var x := at.x + 0.35 + i * 0.88
		b.tube(Vector3(x, at.y + 0.95, at.z - 0.05), Vector3(x, 8.0, at.z - 0.1), 0.025, 0.025, "steel")
	b.add_on(func() -> void:
		b.box(Vector3(at.x + 1.75, 7.72, at.z - 0.08), Vector3(3.9, 0.08, 0.08), "steel", Role.METAL)
		for x: float in [at.x + 0.1, at.x + 1.8, at.x + 3.5]:
			b.tube(Vector3(x, 7.72, at.z - 0.08), Vector3(x, 7.68, at.z - 0.75), 0.035, 0.035, "steel")
		for i in 4:
			b.box(Vector3(at.x + 0.3 + i * 0.88, 7.6, at.z - 0.05), Vector3(0.06, 0.4, 0.06), "steel", Role.METAL))

static func _nurse(b: WardKit) -> void:
	var p := WardPlan.face_a(12.2)
	var at := Vector3(p.x + 1.75, 6.6, p.y + 1.1)
	b.box(at - Vector3(0, 0, 0.1), Vector3(1.05, 1.05, 0.1), "cloth1", Role.SHEET)
	const E := 0.17
	const F := 0.42
	var cross: Array[Vector3] = []
	for q: Vector2 in [Vector2(-E, F), Vector2(E, F), Vector2(E, E), Vector2(F, E), Vector2(F, -E), Vector2(E, -E), Vector2(E, -F),
			Vector2(-E, -F), Vector2(-E, -E), Vector2(-F, -E), Vector2(-F, E), Vector2(-E, E), Vector2(-E, F)]:
		cross.append(at + Vector3(q.x, q.y, 0))
	b.neon(cross, 0.036, "njade", 0.02)
	b.glow(at + Vector3(0, 0, 0.6), "njade", 0.8, 0.02)
	b.add_on(func() -> void:
		b.box(at - Vector3(0, 0, 0.06), Vector3(0.9, 0.09, 0.09), "steel", Role.METAL)
		b.box(at - Vector3(0, 0, 0.06), Vector3(0.09, 0.9, 0.09), "steel", Role.METAL)
		for y: float in [6.3, 6.9]:
			_arm(b, WardPlan.face_a(12.0), y, Vector3(at.x - 0.3, y, at.z - 0.16)))

static func _lighthouse_o(b: WardKit) -> void:
	var p := WardPlan.face_b(7.2)
	var c := Vector3(p.x - 0.2, 18.6, p.y + 0.35)
	var lit: Array[Vector3] = []
	var dead: Array[Vector3] = []
	for i in 27:
		var a := i / 26.0 * 6.283
		var v := c + Vector3(cos(a), sin(a), 0) * 1.55
		if i <= 20:
			lit.append(v)
		if i >= 20:
			dead.append(v)
	b.neon(lit, 0.075, "nsalv", 0.08)
	b.neon(dead, 0.075, "nsalv", 0.08, Tube.DEAD)
	b.glow(c + Vector3(0, 0, 0.7), "nsalv", 1.5, 0.08)
	for side: float in [-1.0, 1.0]:
		b.tube(Vector3(c.x + side * 0.9, 16.6, c.z - 0.1), Vector3(c.x + side * 1.1, 17.6, c.z - 0.05), 0.05, 0.05, "rust")
	b.add_on(func() -> void:
		for side: float in [-1.0, 1.0]:
			b.tube(Vector3(c.x + side * 0.9, 16.75, c.z - 0.1), Vector3(p.x + 1.0 + side * 0.9, 16.75, p.y - 0.3), 0.05, 0.05, "rust")
		b.tube(Vector3(c.x - 1.0, 17.45, c.z - 0.08), Vector3(c.x + 1.0, 17.45, c.z - 0.08), 0.05, 0.05, "rust"))

static func _rooms(b: WardKit) -> void:
	WardPlan.push_tower_c(b)
	b.neon_text("ROOMS", Vector3(11.4, 22.2, 0.7), 2.0, "npink", {"stack": true, "dead": [2], "failing": [4], "comes_on": 0.18, "radius": 0.12})
	b.box(Vector3(12.1, 18, 0.45), Vector3(2.6, 12.6, 0.2), "nboard", Role.WOOD)
	b.neon_text("8", Vector3(8.2, 2.0, 0.6), 2.2, "namber", {"radius": 0.13, "comes_on": 0.0})
	b.neon([Vector3(7.2, 1.5, 0.6), Vector3(8, 1.8, 0.6), Vector3(8.8, 1.5, 0.6), Vector3(9.6, 1.8, 0.6), Vector3(10.4, 1.5, 0.6)], 0.12, "namber", 0.0)
	b.add_on(func() -> void:
		b.box(Vector3(8.8, 1.65, 0.48), Vector3(3.3, 0.1, 0.1), "steel", Role.METAL)
		for x: float in [7.6, 10.0]:
			b.tube(Vector3(x, 1.65, 0.0), Vector3(x, 1.65, 0.48), 0.05, 0.05, "steel"))
	b.pop()

# Red or green, to keep the channel between
static func channel_buoy(b: WardKit, at: Vector3, paint: String) -> void:
	b.pillar(at + Vector3(0, -0.5, 0), 0.5, 0.42, 0.75, "hull" if paint == "nred" else "cabin2", Role.TANK, {"sides": 9})
	for leg: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1)]:
		b.tube(at + Vector3(leg.x * 0.35, 0.2, leg.y * 0.35), at + Vector3(0, 1.6, 0), 0.035, 0.035, "steel")
	b.lamp(at + Vector3(0, 1.72, 0), 0.19, paint, 1.1)

static func _festoon(b: WardKit, p: Vector2, q: Vector2, out: Vector3, end_y: float, sag: float, paints: Array) -> void:
	var a := Vector3(p.x + out.x, out.y, p.y + out.z)
	var c := Vector3(q.x + out.x, end_y, q.y + out.z)
	b.cable(a, c, sag, 0.016, "cable", 9)
	for i in range(1, 9):
		b.lamp(WardMesher.along_cable(a, c, sag, i / 9.0) - Vector3(0, 0.12, 0), 0.085, paints[i % 5], 0.35)
