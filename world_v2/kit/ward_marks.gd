class_name WardMarks
extends RefCounted
# What marks each fishing spot, about its foot at the waterline, its face to +z

const Role := WardPalette.Role
const EXACT := {"exact": true}

static func build(b: WardKit, spot: String) -> void:
	match spot:
		"canal": _stone_lantern(b)
		"market": _market(b)
		"drain": _outfall(b)
		"arcade": _cabinet(b)
		"floodgate": _tide_gauge(b)
		"estuary": _light_buoy(b)

static func _stone_lantern(b: WardKit) -> void:
	b.pillar(Vector3(0, -4, 0), 0.42, 0.36, 4.5, "slab", Role.WALL, {"sides": 8})
	b.pillar(Vector3(0, 0.5, 0), 0.22, 0.18, 1.0, "tarp3", Role.WALL, {"sides": 8})
	b.box(Vector3(0, 1.58, 0), Vector3(0.8, 0.16, 0.8), "slab")
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		b.box(Vector3(corner.x * 0.28, 1.95, corner.y * 0.28), Vector3(0.1, 0.6, 0.1), "tarp3")
	b.lamp(Vector3(0, 1.95, 0), 0.22, "namber", 1.6)
	b.pillar(Vector3(0, 2.25, 0), 0.75, 0.12, 0.42, "sheet2", Role.SHEET, {"sides": 4})
	b.ball(Vector3(0, 2.78, 0), Vector3.ONE * 0.12, "funnel", Role.METAL, {"sides": 6})
	b.cable(Vector3(-0.42, 1.5, 0.42), Vector3(0.42, 1.5, 0.42), 0.12, 0.03, "rope", 6)
	for x: float in [-0.2, 0.2]:
		b.cloth(Vector3(x, 1.4, 0.43), 0.16, 0.34, "cloth1", {"sway": 0.6})

# A stall afloat under a fat tin fish
static func _market(b: WardKit) -> void:
	for x: float in [-0.95, 0.0, 0.95]:
		b.tube(Vector3(x, 0.05, -0.85), Vector3(x, 0.05, 0.85), 0.3, 0.3, "tank" if x == 0.0 else "sheet1", Role.TANK, {"sides": 9})
	for i in 6:
		b.box(Vector3(-1.2 + i * 0.48, 0.42, 0), Vector3(0.44, 0.1, 1.9), "wood" if i % 2 else "wood2", Role.WOOD)
	for x: float in [-1.25, 1.25]:
		b.pillar(Vector3(x, -6, -0.7), 0.13, 0.11, 10.2, "wood2", Role.WOOD)
	b.lamp(Vector3(-1.25, 4.35, -0.7), 0.17, "njade", 1.4)
	b.lamp(Vector3(1.25, 4.35, -0.7), 0.17, "namber", 1.4)
	b.box(Vector3(0, 2.28, -0.7), Vector3(2.7, 0.56, 0.1), "nboard", Role.WOOD, EXACT)
	for y: float in [1.95, 2.61]:
		b.box(Vector3(0, y, -0.7), Vector3(2.7, 0.09, 0.14), "sheet2", Role.WOOD, EXACT)
	WardPeriod.lettering(b, "MARKET", Vector3(0, 2.1, -0.6), 0.36, "ncream", "cloth2")
	b.tube(Vector3(0, 2.6, -0.7), Vector3(0, 3.1, -0.7), 0.06, 0.06, "steel")
	b.push(0, 3.5, -0.7)
	_fat_fish(b)
	b.pop()
	b.box(Vector3(0, 0.85, 0.05), Vector3(2.1, 0.76, 0.6), "tarp1", Role.WOOD, EXACT)
	b.box(Vector3(0, 1.26, 0.05), Vector3(2.24, 0.07, 0.74), "frame", Role.WOOD, EXACT)
	WardPeriod.stripes(b, Vector3(0, 1.02, 0.364), 2.1, 0.15)
	WardPeriod.harbour_mark(b, Vector3(0, 0.56, 0.36), 0.085, false)
	for x: float in [-0.7, 0.0]:
		b.box(Vector3(x, 1.38, 0.08), Vector3(0.6, 0.18, 0.5), "wood", Role.WOOD, EXACT)
		b.ball(Vector3(x, 1.45, 0.08), Vector3(0.27, 0.09, 0.22), "cloth1", Role.TANK, {"sides": 7, "lump": 0.2})
		for i in 3:
			b.ball(Vector3(x - 0.15 + i * 0.15, 1.54, 0.08), Vector3(0.05, 0.05, 0.2), ["tank", "sheet2", "tank"][i], Role.TANK, {"sides": 6})
	WardPeriod.crt(b, Vector3(0.72, 1.295, 0.1), 0.5, "sheet2", "wave", "npink")

static func _fat_fish(b: WardKit) -> void:
	b.box(Vector3(0.25, 0.02, 0), Vector3(1.9, 0.12, 0.2), "steel", Role.METAL, EXACT)
	b.box(Vector3(0.05, 0.03, 0), Vector3(0.12, 0.92, 0.1), "steel", Role.METAL, EXACT)
	b.ball(Vector3.ZERO, Vector3(1.0, 0.58, 0.27), "e0982e", Role.LAMP, {"sides": 14, "random": 0.04})
	b.ball(Vector3(-0.08, -0.13, 0), Vector3(0.82, 0.4, 0.29), "ncream", Role.LAMP, {"sides": 12, "random": 0.04})
	for up: float in [-1.0, 1.0]:
		b.push(1.14, up * 0.24, 0, 0, 0, up * 0.75)
		b.ball(Vector3.ZERO, Vector3(0.42, 0.17, 0.12), "sheet2", Role.TANK, {"sides": 9})
		b.pop()
		b.ball(Vector3(-0.58, 0.14, up * 0.2), Vector3(0.13, 0.13, 0.07), "cloth1", Role.TANK, {"sides": 9})
		b.ball(Vector3(-0.6, 0.14, up * 0.26), Vector3(0.06, 0.06, 0.03), "nboard", Role.TANK, {"sides": 7})
	b.ball(Vector3(0.1, 0.56, 0), Vector3(0.42, 0.16, 0.08), "sheet2", Role.TANK, {"sides": 9})
	var round_it: Array[Vector3] = []
	for i in 21:
		var a := TAU * i / 20.0
		round_it.append(Vector3(cos(a) * 1.03, sin(a) * 0.61, 0))
	b.neon(round_it, 0.045, "npink", 0.04)

# A storm drain with something lit behind its bars
static func _outfall(b: WardKit) -> void:
	const MOUTH := Vector3(0, 0.62, -0.17)
	b.box(Vector3(0, 0.3, -1.05), Vector3(2.3, 2.6, 1.7), "slab", Role.WALL, EXACT)
	b.box(Vector3(0, 1.67, -1.05), Vector3(2.5, 0.14, 1.78), "slab", Role.WALL, EXACT)
	b.tube(MOUTH - Vector3(0, 0, 0.05), MOUTH, 0.84, 0.84, "6fe3a0", Role.LAMP, {"sides": 20, "exact": true, "random": 0.03})
	b.glow(MOUTH + Vector3(0, 0, 0.8), "6fe3a0", 2.2, 0.03)
	for i in 14:
		var a := TAU * i / 14.0
		var c := TAU * (i + 1) / 14.0
		b.tube(MOUTH + Vector3(cos(a), sin(a), 0.05) * Vector3(0.93, 0.93, 1), MOUTH + Vector3(cos(c), sin(c), 0.05) * Vector3(0.93, 0.93, 1), 0.12, 0.12,
			"tarp1", Role.TANK, {"sides": 7, "exact": true})
	for x: float in [-1.1, 1.1]:
		b.box(Vector3(x, 0.2, 0), Vector3(0.26, 5.0, 0.28), "tarp1", Role.METAL, EXACT)
	b.box(Vector3(0, 2.6, 0), Vector3(2.6, 0.62, 0.5), "slab", Role.WALL, EXACT)
	WardPeriod.stripes(b, Vector3(0, 2.76, 0.264), 2.6, 0.16)
	for i in 7:
		b.tube(Vector3(-0.72 + i * 0.24, -1.5, 0), Vector3(-0.72 + i * 0.24, 2.35, 0), 0.045, 0.045, "steel")
	b.box(Vector3(-1.1, 1.3, 0.15), Vector3(0.08, 1.5, 0.04), "njade", Role.LAMP, {"exact": true, "random": 0.05})
	b.tube(Vector3(1.0, 1.35, 0.1), Vector3(1.0, 1.35, 0.3), 0.05, 0.05, "steel")
	for i in 10:
		var a := TAU * i / 10.0
		var c := TAU * (i + 1) / 10.0
		b.tube(Vector3(1.0 + cos(a) * 0.25, 1.35 + sin(a) * 0.25, 0.28), Vector3(1.0 + cos(c) * 0.25, 1.35 + sin(c) * 0.25, 0.28), 0.035, 0.035, "cloth2")
	for i in 3:
		var out := Vector3(cos(TAU * i / 3.0), sin(TAU * i / 3.0), 0) * 0.25
		b.tube(Vector3(1.0, 1.35, 0.28), Vector3(1.0, 1.35, 0.28) + out, 0.025, 0.025, "cloth2")
	b.pillar(Vector3(1.1, 2.9, 0), 0.06, 0.05, 1.2, "steel")
	b.lamp(Vector3(1.1, 4.2, 0), 0.2, "namber", 1.5)

# A cabinet from the arcade, up to its coin slots and still taking players
static func _cabinet(b: WardKit) -> void:
	b.push(-0.75, -1.15, -0.65, -0.5, 0.35, -0.3)
	b.box(Vector3(0, 0.7, 0), Vector3(0.9, 2.2, 0.8), "cloth4", Role.SHEET, EXACT)
	b.box(Vector3(0, 1.5, 0.42), Vector3(0.74, 0.34, 0.05), "npink", Role.LAMP, {"exact": true, "random": 0.2})
	b.pop()
	b.push(0.1, -0.4, 0, 0, 0.12, 0.1)
	b.box(Vector3(0, 1.0, 0), Vector3(1.4, 3.4, 1.1), "cloth2", Role.SHEET, EXACT)
	for side: float in [-1.0, 1.0]:
		b.push(side * 0.712, 0, 0, side * PI / 2.0)
		WardPeriod.stripes(b, Vector3(0, 1.62, 0), 1.1, 0.24, ["cloth4", "cloth1", "sheet2"])
		b.pop()
		b.box(Vector3(side * 0.74, 1.95, 0.52), Vector3(0.09, 2.0, 0.42), "wood2", Role.WOOD, EXACT)
	b.box(Vector3(0, 1.88, 0.56), Vector3(1.3, 1.04, 0.09), "nboard", Role.TANK, EXACT)
	b.box(Vector3(0, 1.88, 0.615), Vector3(1.08, 0.84, 0.03), "233a63", Role.LAMP, {"exact": true, "random": 0.02})
	for i in 8:
		b.box(Vector3(-0.33 + (i % 4) * 0.22, 2.16 - floorf(i / 4.0) * 0.18, 0.645), Vector3(0.13, 0.09, 0.02), "njade" if i < 4 else "npink", Role.LAMP,
			{"exact": true, "random": 0.02})
	b.box(Vector3(0.1, 1.55, 0.645), Vector3(0.16, 0.07, 0.02), "namber", Role.LAMP, {"exact": true, "random": 0.02})
	b.box(Vector3(0.12, 1.75, 0.645), Vector3(0.025, 0.12, 0.02), "ncream", Role.LAMP, {"exact": true, "random": 0.02})
	b.box(Vector3(0, 1.16, 0.76), Vector3(1.38, 0.16, 0.56), "frame", Role.SHEET, {"exact": true, "turn_x": 0.15})
	b.tube(Vector3(-0.35, 1.22, 0.78), Vector3(-0.35, 1.44, 0.76), 0.022, 0.022, "steel")
	b.ball(Vector3(-0.35, 1.46, 0.76), Vector3.ONE * 0.075, "nred", Role.LAMP, {"sides": 8, "random": 0.02})
	for i in 3:
		b.pillar(Vector3(0.12 + i * 0.19, 1.2, 0.78), 0.06, 0.06, 0.07, ["namber", "njade", "npink"][i], Role.LAMP, {"sides": 8, "exact": true, "random": 0.02})
	b.box(Vector3(0, 0.75, 0.56), Vector3(0.6, 0.4, 0.05), "steel", Role.METAL, EXACT)
	b.box(Vector3(0.14, 0.8, 0.595), Vector3(0.05, 0.14, 0.02), "namber", Role.LAMP, {"exact": true, "random": 0.02})
	b.box(Vector3(0, 2.95, 0.05), Vector3(1.66, 0.62, 1.2), "wood2", Role.WOOD, EXACT)
	b.tube(Vector3(-0.83, 2.95, 0.65), Vector3(0.83, 2.95, 0.65), 0.31, 0.31, "wood2", Role.WOOD, {"sides": 14, "exact": true})
	b.box(Vector3(0, 2.95, 0.95), Vector3(1.5, 0.44, 0.05), "npink", Role.LAMP, {"exact": true, "random": 0.03})
	WardPeriod.lettering(b, "PLAY", Vector3(0, 2.79, 1.03), 0.33, "ncream", "nboard")
	b.lamp(Vector3(0, 3.4, 0), 0.17, "njade", 1.2)
	b.pop()

# Fat painted bands, with the tide's height lit up the front in cyan and the last of it in red
static func _tide_gauge(b: WardKit) -> void:
	const BAND := 0.55
	b.pillar(Vector3(0, -8, 0), 0.66, 0.56, 8.5, "slab", Role.WALL, {"sides": 12, "exact": true})
	for i in 9:
		b.pillar(Vector3(0, 0.5 + i * BAND, 0), 0.38, 0.38, BAND * 0.99, ["cloth1", "sheet2", "cloth1", "cloth4", "cloth1", "cloth2"][i % 6], Role.TANK, {"sides": 14, "exact": true})
	b.box(Vector3(0, 2.95, 0.4), Vector3(0.3, 4.6, 0.08), "nboard", Role.TANK, EXACT)
	for i in 14:
		b.box(Vector3(0, 0.9 + i * 0.32, 0.45), Vector3(0.18 if i % 3 else 0.26, 0.14, 0.04), "njade" if i < 9 else "namber" if i < 11 else "nred", Role.LAMP,
			{"exact": true, "random": 0.02})
	b.pillar(Vector3(0, 5.44, 0), 0.8, 0.8, 0.16, "frame", Role.WALL, {"sides": 14, "exact": true})
	b.pillar(Vector3(0, 5.6, 0), 0.42, 0.38, 0.75, "cloth1", Role.TANK, {"sides": 12, "exact": true})
	WardPeriod.harbour_mark(b, Vector3(0, 5.97, 0.44), 0.26, true)
	b.lamp(Vector3(0, 6.7, 0), 0.32, "nred", 2.0)
	b.pillar(Vector3(0, 6.98, 0), 0.52, 0.12, 0.32, "sheet2", Role.SHEET, {"sides": 12, "exact": true})
	for i in 4:
		var a := (i + 0.5) * TAU / 4.0
		b.tube(Vector3(cos(a) * 0.36, 6.3, sin(a) * 0.36), Vector3(cos(a) * 0.4, 7.0, sin(a) * 0.4), 0.03, 0.03, "rust")
	b.push(0.62, 6.15, 0, 0.9)
	b.tube(Vector3(-0.1, -0.6, 0), Vector3(0, 0, 0), 0.035, 0.035, "steel")
	b.ball(Vector3(0, 0, 0.06), Vector3(0.28, 0.28, 0.07), "cloth1", Role.TANK, {"sides": 12})
	b.tube(Vector3(0, 0, 0.1), Vector3(0, 0, 0.34), 0.015, 0.015, "steel")
	b.ball(Vector3(0, 0, 0.35), Vector3.ONE * 0.05, "nred", Role.LAMP, {"sides": 6, "random": 0.02})
	b.pop()
	b.ladder(Vector3(0, 0.2, -0.5), Vector3(0, 5.6, -0.5))
	for y: float in [1.2, 4.2]:
		b.box(Vector3(0, y, -0.43), Vector3(0.5, 0.07, 0.2), "steel", Role.METAL, EXACT)

# The last light before open water, run off the sun
static func _light_buoy(b: WardKit) -> void:
	b.pillar(Vector3(0, -0.6, 0), 1.14, 1.08, 0.86, "sheet2", Role.TANK, {"sides": 16, "exact": true})
	b.pillar(Vector3(0, 0.26, 0), 1.1, 1.06, 0.18, "cloth1", Role.TANK, {"sides": 16, "exact": true})
	b.pillar(Vector3(0, 0.44, 0), 1.08, 0.98, 0.18, "cloth4", Role.TANK, {"sides": 16, "exact": true})
	for i in 4:
		var a := i * TAU / 4.0 + TAU / 8.0
		b.tube(Vector3(cos(a) * 0.8, 0.6, sin(a) * 0.8), Vector3(cos(a) * 0.3, 3.7, sin(a) * 0.3), 0.07, 0.07, "hull")
	b.box(Vector3(0, 1.95, 0), Vector3(0.86, 0.08, 0.86), "rust", Role.METAL, EXACT)
	b.box(Vector3(0, 1.5, 0.63), Vector3(0.9, 0.62, 0.06), "nboard", Role.TANK, {"exact": true, "turn_x": -0.16})
	b.push(0, 1.5, 0.675, 0, -0.16)
	WardPeriod.harbour_mark(b, Vector3.ZERO, 0.27, true)
	b.pop()
	b.ball(Vector3(0, 2.4, 0), Vector3(0.3, 0.36, 0.3), "funnel", Role.METAL, {"sides": 10})
	b.tube(Vector3(0, 2.0, 0), Vector3(0, 3.75, 0), 0.03, 0.03, "steel")
	b.box(Vector3(0, 3.75, 0), Vector3(1.0, 0.1, 1.0), "rust", Role.METAL, EXACT)
	b.lamp(Vector3(0, 4.18, 0), 0.38, "namber", 2.6)
	b.pillar(Vector3(0, 4.55, 0), 0.54, 0.08, 0.28, "cloth2", Role.SHEET, {"sides": 12, "exact": true})
	for i in 4:
		var a := i * TAU / 4.0
		b.tube(Vector3(cos(a) * 0.45, 3.75, sin(a) * 0.45), Vector3(cos(a) * 0.43, 4.6, sin(a) * 0.43), 0.03, 0.03, "hull")
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(side * 0.8, 3.55, 0), Vector3(0.62, 0.05, 0.8), "panel", Role.PANEL, {"exact": true, "turn_z": side * -0.5})
	b.tube(Vector3(0.4, 3.8, -0.4), Vector3(0.4, 5.3, -0.4), 0.02, 0.015, "steel")
	b.ball(Vector3(0.4, 5.32, -0.4), Vector3.ONE * 0.07, "nred", Role.LAMP, {"sides": 6, "random": 0.02})
