class_name Keepsakes
extends Node3D
# What the neighbours lost, back beside them on the roof. Each is built standing on its spot, facing +z.

const Role := WardPalette.Role
const EXACT := {"exact": true}

var _made := {}

func _init() -> void:
	name = "Keepsakes"

func shown() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_made.keys())
	return ids

# True if anything came or went
func show_only(found: Dictionary) -> bool:
	var changed := false
	for id: String in RooftopPlan.KEEPSAKES:
		var wanted := Treasures.is_home(found, id)
		if wanted == _made.has(id):
			continue
		changed = true
		if wanted:
			_made[id] = build(id)
			add_child(_made[id])
		else:
			_made[id].free()
			_made.erase(id)
	return changed

static func build(id: String) -> Node3D:
	var kit := WardKit.new(31)
	var draw := {"soup_pot": _soup_pot, "arcade_cabinet": _arcade_cabinet, "delivery_bike": _delivery_bike, "accordion": _accordion,
		"stone_lantern": _stone_lantern, "star_globe": _star_globe}
	(draw[id] as Callable).call(kit)
	var made := Node3D.new()
	made.name = id
	made.position = RooftopPlan.KEEPSAKES[id][0]
	made.rotation.y = RooftopPlan.KEEPSAKES[id][1]
	for piece in kit.to_pieces(WardLook.SURFACE):
		made.add_child(piece)
	return made

static func _soup_pot(b: WardKit) -> void:
	const COPPER := "b06a3a"
	b.pillar(Vector3.ZERO, 0.25, 0.28, 0.34, COPPER, Role.TANK, {"sides": 16, "exact": true})
	b.pillar(Vector3(0, 0.34, 0), 0.31, 0.31, 0.045, "d18a50", Role.TANK, {"sides": 16, "exact": true})
	b.pillar(Vector3(0, 0.385, 0), 0.29, 0.1, 0.09, "d18a50", Role.TANK, {"sides": 16, "exact": true, "joined": true})
	b.ball(Vector3(0, 0.5, 0), Vector3.ONE * 0.04, "wood2", Role.WOOD, {"sides": 8})
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(side * 0.31, 0.26, 0), Vector3(0.09, 0.035, 0.16), "wood2", Role.WOOD, EXACT)
	b.tube(Vector3(0.13, 0.42, 0.1), Vector3(0.36, 0.7, 0.16), 0.014, 0.014, "wood", Role.WOOD, EXACT)

static func _arcade_cabinet(b: WardKit) -> void:
	const PURPLE := "3a2f5c"
	b.box(Vector3(0, 0.45, -0.06), Vector3(0.62, 0.9, 0.56), PURPLE, Role.TANK, EXACT)
	b.box(Vector3(0, 1.28, -0.17), Vector3(0.62, 0.78, 0.34), PURPLE, Role.TANK, EXACT)
	b.box(Vector3(0, 1.72, -0.06), Vector3(0.62, 0.22, 0.56), PURPLE, Role.TANK, EXACT)
	b.box(Vector3(0, 0.95, 0.14), Vector3(0.6, 0.07, 0.34), "nboard", Role.TANK, {"turn_x": 0.2, "exact": true})
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(side * 0.32, 0.92, -0.06), Vector3(0.03, 1.84, 0.6), "npink", Role.TANK, EXACT)
	b.box(Vector3(0, 1.32, 0.012), Vector3(0.5, 0.42, 0.02), "16322f", Role.LAMP, {"exact": true, "random": 0.02})
	for i in 3:
		b.box(Vector3(0, 1.42 - i * 0.1, 0.028), Vector3(0.3 - i * 0.06, 0.03, 0.01), ["namber", "njade", "njade"][i], Role.LAMP, {"exact": true, "random": 0.02})
	b.box(Vector3(0, 1.72, 0.228), Vector3(0.56, 0.17, 0.02), "namber", Role.LAMP, {"exact": true, "random": 0.02})
	WardPeriod.lettering(b, "HEX", Vector3(0, 1.665, 0.25), 0.11, "cloth2", "nboard", Role.TANK)
	b.pillar(Vector3(-0.15, 0.98, 0.16), 0.012, 0.012, 0.09, "steel")
	b.ball(Vector3(-0.15, 1.09, 0.16), Vector3.ONE * 0.032, "nred", Role.TANK, {"sides": 8})
	for i in 3:
		b.pillar(Vector3(0.03 + i * 0.09, 0.975, 0.18), 0.028, 0.028, 0.025, ["namber", "njade", "npink"][i], Role.TANK, {"sides": 8, "exact": true})
	b.box(Vector3(0, 0.45, 0.225), Vector3(0.24, 0.3, 0.015), "steel", Role.METAL, EXACT)
	b.glow(Vector3(0, 1.4, 0.6), "njade", 0.4, 0.02)

static func _delivery_bike(b: WardKit) -> void:
	const FRAME := "sheet2"
	for z: float in [-0.52, 0.52]:
		b.push(0, 0.34, z, PI / 2.0)
		HomeProps.ring(b, Vector3.ZERO, 0.31, 0.03, "rubber", true)
		for i in 4:
			var out := Vector3(cos(i * PI / 4.0), sin(i * PI / 4.0), 0) * 0.3
			b.tube(-out, out, 0.006, 0.006, "steel", Role.CABLE, {"sides": 3})
		b.pop()
	var seat := Vector3(0, 0.82, -0.2)
	var pedals := Vector3(0, 0.3, -0.05)
	var head := Vector3(0, 0.8, 0.36)
	for bar: Array in [[pedals, seat], [pedals, head], [seat - Vector3(0, 0.08, 0), head], [pedals, Vector3(0, 0.34, -0.52)], [seat - Vector3(0, 0.08, 0), Vector3(0, 0.34, -0.52)],
			[head + Vector3(0, 0.12, -0.03), Vector3(0, 0.34, 0.52)]]:
		b.tube(bar[0], bar[1], 0.026, 0.026, FRAME, Role.TANK, EXACT)
	b.box(seat + Vector3(0, 0.03, -0.02), Vector3(0.13, 0.05, 0.26), "wood2", Role.WOOD, EXACT)
	b.tube(Vector3(-0.27, 0.99, 0.3), Vector3(0.27, 0.99, 0.3), 0.018, 0.018, "steel", Role.METAL, EXACT)
	b.tube(head + Vector3(0, 0.1, -0.03), Vector3(0, 0.99, 0.3), 0.02, 0.02, "steel", Role.METAL, EXACT)
	b.ball(Vector3(0.14, 1.03, 0.31), Vector3.ONE * 0.03, "funnel", Role.METAL, {"sides": 8})
	b.tube(Vector3(-0.1, 0.3, -0.05), Vector3(0.1, 0.3, -0.05), 0.014, 0.014, "steel", Role.METAL, EXACT)
	b.tube(Vector3(0.05, 0.34, -0.3), Vector3(0.2, 0.0, -0.36), 0.014, 0.014, "steel", Role.METAL, EXACT)  # Its stand
	HomeProps.crate(b, Vector3(0, 0.78, 0.6), Vector3(0.42, 0.28, 0.34), "wood", 0.0)

static func _accordion(b: WardKit) -> void:
	b.box(Vector3(0, 0.09, 0), Vector3(0.62, 0.18, 0.42), "cloth2", Role.WOOD, EXACT)
	b.box(Vector3(0, 0.185, 0), Vector3(0.57, 0.02, 0.37), "wood2", Role.CLOTH, EXACT)
	b.box(Vector3(0, 0.39, -0.24), Vector3(0.62, 0.42, 0.07), "cloth2", Role.WOOD, {"turn_x": -0.25, "exact": true})
	b.box(Vector3(0, 0.38, -0.2), Vector3(0.55, 0.35, 0.02), "cloth4", Role.CLOTH, {"turn_x": -0.25, "exact": true})
	for i in 7:  # The bellows, a little open
		b.box(Vector3(-0.09 + i * 0.03, 0.29, 0.0), Vector3(0.02, 0.21 if i % 2 else 0.24, 0.24 if i % 2 else 0.28), "nboard" if i % 2 else "sheet2", Role.CLOTH, EXACT)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(side * 0.17, 0.3, 0.0), Vector3(0.13, 0.26, 0.3), "sheet1", Role.TANK, EXACT)
	for i in 6:
		b.box(Vector3(0.12 + i * 0.018, 0.3, 0.158), Vector3(0.014, 0.18, 0.012), "nboard" if i % 2 else "cloth1", Role.TANK, EXACT)

static func _stone_lantern(b: WardKit) -> void:
	const STONE := "a09c8c"
	const DARK := "8d8a7c"
	b.pillar(Vector3.ZERO, 0.27, 0.24, 0.13, DARK, Role.TANK, {"sides": 6, "exact": true})
	b.pillar(Vector3(0, 0.13, 0), 0.1, 0.085, 0.42, STONE, Role.TANK, {"sides": 8, "exact": true})
	b.pillar(Vector3(0, 0.55, 0), 0.13, 0.24, 0.1, DARK, Role.TANK, {"sides": 6, "exact": true})
	b.pillar(Vector3(0, 0.65, 0), 0.12, 0.12, 0.2, "namber", Role.LAMP, {"sides": 6, "exact": true, "random": 0.1})
	for i in 6:
		var at := Vector3(cos(i * TAU / 6.0), 0, sin(i * TAU / 6.0)) * 0.155
		b.pillar(at + Vector3(0, 0.65, 0), 0.03, 0.03, 0.2, STONE, Role.TANK, {"sides": 5, "exact": true})
	b.pillar(Vector3(0, 0.85, 0), 0.34, 0.3, 0.05, "leaf2", Role.TANK, {"sides": 6, "exact": true})
	b.pillar(Vector3(0, 0.9, 0), 0.3, 0.07, 0.15, DARK, Role.TANK, {"sides": 6, "exact": true, "joined": true})
	b.ball(Vector3(0, 1.1, 0), Vector3(0.06, 0.07, 0.06), STONE, Role.TANK, {"sides": 8})
	b.glow(Vector3(0, 0.8, 0.35), "namber", 0.6, 0.1)

static func _star_globe(b: WardKit) -> void:
	const MIDDLE := Vector3(0, 0.86, 0)
	b.pillar(Vector3.ZERO, 0.21, 0.17, 0.05, "wood2", Role.WOOD, {"sides": 12, "exact": true})
	b.pillar(Vector3(0, 0.05, 0), 0.035, 0.03, 0.5, "wood", Role.WOOD, {"sides": 8, "exact": true})
	b.ball(MIDDLE, Vector3.ONE * 0.25, "2a3a66", Role.TANK, {"sides": 16})
	HomeProps.ring(b, MIDDLE, 0.3, 0.014, "funnel", true, Role.METAL, 20)
	HomeProps.ring(b, MIDDLE, 0.3, 0.018, "wood2", false, Role.WOOD, 20)
	for i in 26:
		var up := 1.0 - 2.0 * (i + 0.5) / 26.0
		var a := i * 2.4
		var out := Vector3(cos(a) * sqrt(1.0 - up * up), up, sin(a) * sqrt(1.0 - up * up))
		b.ball(MIDDLE + out * 0.245, Vector3.ONE * (0.017 if i % 4 else 0.027), "ncream", Role.LAMP, {"sides": 5, "random": 0.3})
