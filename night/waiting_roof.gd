class_name WaitingRoof
extends RefCounted
# Where people sat out the flood till the boats came: a drinks machine running off the sun, somewhere to sit, and HELP for whoever flew over

const Role := WardPalette.Role
const EXACT := {"exact": true}
const FROM_DUSK := 0.05
const DECK := 0.7  # Metres over the water
const SIZE := Vector2(5.4, 3.4)
const PITCH := 0.7
const LEFT := ["8e3026", "3a1512"]  # The one drink nobody wanted: tin and label

static func draw(kit: NightKit, at: Vector2, turn: float) -> void:
	kit.push(at.x, DECK, at.y, turn)
	kit.box(Vector3(0, -1.2, 0), Vector3(SIZE.x, 2.4, SIZE.y), "wallC", Role.WALL, EXACT)
	kit.box(Vector3(0, 0.02, 0), Vector3(SIZE.x - 0.3, 0.06, SIZE.y - 0.3), "slab", Role.TANK, EXACT)
	_machine(kit, Vector3(-1.75, 0.04, -1.0))
	_shelter(kit)
	_seats(kit)
	_rails(kit)
	kit.tube(Vector3(2.45, 0, -1.5), Vector3(2.3, 6.4, -1.45), 0.12, 0.08, "wood2", Role.WOOD)
	kit.box(Vector3(1.7, 6.0, -1.4), Vector3(1.6, 0.09, 0.09), "wood2", Role.WOOD)
	NightLandmarks.paper_lantern(kit, Vector3(1.05, 6.0, -1.4), 0.7, 0.44)
	kit.pop()

static func _machine(kit: WardKit, at: Vector3) -> void:
	kit.push(at.x, at.y, at.z, 0, 0, 0.03)
	kit.box(Vector3(0, 1.5, 0), Vector3(1.6, 3.0, 1.1), "cloth2", Role.TANK, EXACT)
	kit.box(Vector3(0, 2.72, 0.56), Vector3(1.5, 0.5, 0.05), "nboard", Role.TANK, EXACT)
	kit.neon_text("COLD", Vector3(-0.51, 2.54, 0.63), 0.36, "nred", {"comes_on": FROM_DUSK, "slick": true, "radius": 0.035, "failing": [2]})
	kit.box(Vector3(-0.12, 1.75, 0.55), Vector3(1.2, 1.3, 0.04), "ffe2ae", Role.NEON, {"exact": true, "random": FROM_DUSK})
	for row in 3:
		kit.box(Vector3(-0.12, 1.16 + row * 0.42, 0.62), Vector3(1.2, 0.06, 0.16), "steel", Role.TANK, EXACT)
	for i in 5:
		WardPeriod.tin(kit, Vector3(-0.62 + i * 0.25, 1.19, 0.64), 0.09, 0.3, LEFT[0], LEFT[1])
	kit.box(Vector3(0.65, 1.7, 0.57), Vector3(0.18, 0.9, 0.06), "steel", Role.TANK, EXACT)
	kit.box(Vector3(-0.1, 0.55, 0.57), Vector3(1.0, 0.36, 0.06), "nboard", Role.TANK, EXACT)
	_days_counted(kit)
	FloodMast.sun_panel(kit, Vector3(-0.12, 2.95, -0.1), Vector2(1.45, 1.25), 0.0)
	kit.tube(Vector3(0.5, 3.3, -0.4), Vector3(0.84, 2.6, -0.4), 0.04, 0.04, "nboard", Role.TANK)
	kit.pop()

# Scratched up on its back in fives
static func _days_counted(kit: WardKit) -> void:
	kit.push(0, 1.7, -0.57, PI)
	for five in 2:
		for i in 4:
			kit.box(Vector3(-0.55 + five * 0.62 + i * 0.13, 0, 0), Vector3(0.06, 0.5, 0.02), "cloth1", Role.TANK, EXACT)
		kit.box(Vector3(-0.35 + five * 0.62, 0, 0.01), Vector3(0.06, 0.68, 0.02), "cloth1", Role.TANK, {"exact": true, "turn_z": 0.9})
	kit.pop()

# A lean-to of sheet iron, its roof tipped to be read from the sea and the air
static func _shelter(kit: WardKit) -> void:
	const ROOF := Vector2(3.5, 2.5)
	for x: float in [-0.7, 2.55]:
		kit.box(Vector3(x, 1.9, -1.5), Vector3(0.16, 3.8, 0.16), "wood2", Role.WOOD, EXACT)
		kit.box(Vector3(x, 1.15, 0.25), Vector3(0.16, 2.3, 0.16), "wood2", Role.WOOD, EXACT)
	kit.box(Vector3(0.93, 1.3, -1.55), Vector3(3.2, 2.6, 0.1), "cloth4", Role.WOOD, EXACT)
	kit.push(0.93, 3.1, -0.65, 0, PITCH - PI / 2.0)
	kit.box(Vector3.ZERO, Vector3(ROOF.x, ROOF.y, 0.12), "wood2", Role.TANK, EXACT)
	FloodMast.painted(kit, "HELP", Vector3(-1.42, -0.92, 0.075), Vector2(0.56, 1.84), 0.26, 0.22, "cloth1")
	kit.pop()

static func _seats(kit: WardKit) -> void:
	kit.push(0.62, 0.05, 0.35, 0.04)
	HomeProps.sofa(kit, "sheet2", ["cloth1"], "cloth4")
	kit.pop()
	_chair(kit, Vector3(2.15, 0.05, 0.75), -0.3, "cloth4")
	_chair(kit, Vector3(-1.05, 0.05, 0.85), 0.35, "cloth3")
	kit.push(2.15, 0.05, 0.75, -0.3)
	for i in 3:
		kit.box(Vector3(0, 0.56 + i * 0.1, 0.04), Vector3(0.6, 0.1, 0.5), ["cloth2", "cloth1", "cloth3"][i], Role.CLOTH, EXACT)
	kit.pop()
	HomeProps.pouffe(kit, Vector3(1.2, 0.05, 1.2), 0.42, "cloth2")
	for i in 2:
		WardPeriod.tin(kit, Vector3(1.1 + i * 0.22, 0.47, 1.2), 0.08, 0.2, ["cloth4", "cloth2"][i])

# A moulded chair on a stubby foot, facing +z
static func _chair(kit: WardKit, at: Vector3, turn: float, paint: String) -> void:
	kit.push(at.x, at.y, at.z, turn)
	kit.pillar(Vector3.ZERO, 0.3, 0.12, 0.35, "cloth1", Role.TANK, {"sides": 10, "exact": true})
	kit.box(Vector3(0, 0.42, 0), Vector3(0.78, 0.18, 0.74), paint, Role.TANK, EXACT)
	kit.box(Vector3(0, 0.85, -0.34), Vector3(0.78, 0.86, 0.16), paint, Role.TANK, {"turn_x": -0.14, "exact": true})
	kit.pop()

static func _rails(kit: WardKit) -> void:
	const OUT := Vector2(2.6, 1.6)
	const HIGH := 0.85
	for run: Array in [[Vector2(-OUT.x, -OUT.y), Vector2(OUT.x, -OUT.y), 6], [Vector2(-OUT.x, -OUT.y), Vector2(-OUT.x, OUT.y), 4], [Vector2(OUT.x, -OUT.y), OUT, 4], [Vector2(-0.6, OUT.y), OUT, 4]]:
		var from := Vector3(run[0].x, HIGH, run[0].y)
		var to := Vector3(run[1].x, HIGH, run[1].y)
		kit.tube(from, to, 0.05, 0.05, "steel", Role.METAL, EXACT)
		for i: int in run[2] + 1:
			var at := from.lerp(to, float(i) / run[2])
			kit.box(Vector3(at.x, HIGH / 2.0, at.z), Vector3(0.09, HIGH, 0.09), "steel", Role.METAL, EXACT)
	_blanket(kit, Vector3(1.95, HIGH, OUT.y), 0.0, ["cloth4", "sheet2", "cloth2"])
	_blanket(kit, Vector3(OUT.x, HIGH, 0.6), PI / 2.0, ["cloth3", "cloth1", "cloth3"])
	_blanket(kit, Vector3(1.6, HIGH, -OUT.y), PI, ["cloth4", "sheet2", "cloth2"])
	_blanket(kit, Vector3(-OUT.x, HIGH, 0.6), -PI / 2.0, ["cloth2", "cloth1", "cloth2"])
	HomeProps.lifebuoy(kit, Vector3(-0.05, 0.5, OUT.y + 0.05), 0.36)
	_ladder(kit, Vector3(-1.9, 0, SIZE.y / 2.0))

# Aired over a rail, its outside facing +z
static func _blanket(kit: WardKit, at: Vector3, turn: float, stripes: Array) -> void:
	kit.push(at.x, at.y, at.z, turn)
	for i in 3:
		var x := (i - 1) * 0.42
		kit.box(Vector3(x, 0.06, 0), Vector3(0.42, 0.07, 0.24), stripes[i], Role.CLOTH, EXACT)
		kit.box(Vector3(x, -0.32, 0.1), Vector3(0.42, 0.76, 0.06), stripes[i], Role.CLOTH, EXACT)
	kit.pop()

# Where the boats came alongside
static func _ladder(kit: WardKit, at: Vector3) -> void:
	for side: float in [-0.35, 0.35]:
		kit.tube(at + Vector3(side, 0.9, -0.05), at + Vector3(side, -1.3, -0.05), 0.06, 0.06, "cloth4", Role.TANK, EXACT)
	for i in 5:
		kit.box(at + Vector3(0, 0.3 - i * 0.35, -0.02), Vector3(0.7, 0.08, 0.08), "cloth4", Role.TANK, EXACT)
