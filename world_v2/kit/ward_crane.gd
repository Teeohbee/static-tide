class_name WardCrane
extends RefCounted
# The tower crane, drowned to its cab, mast leaning, its jib drooping until the tip goes under

const Role := WardPalette.Role
const CORNERS := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]

static func build(b: WardKit) -> void:
	b.push(4.6, 0, -27, 0.3, 0, 0.13)
	b.begin_part("crane")
	b.push(0, -20, 0)
	_mast(b)
	b.pop()
	b.box(Vector3(1.2, 7.1, 1), Vector3(1.7, 1.9, 1.6), "crane2", Role.SHEET)
	b.box(Vector3(1.25, 7.3, 1.83), Vector3(1.3, 1, 0.06), "lit", Role.LIT, {"exact": true})
	b.box(Vector3(0, 8.3, 0), Vector3(2.2, 0.4, 2.2), "crane", Role.METAL)
	for corner: Vector2 in CORNERS:
		b.tube(Vector3(corner.x * 0.75, 8.5, corner.y * 0.75), Vector3(0, 12.1, 0), 0.08, 0.08, "crane")
	_jib(b)
	b.push(0.8, 8.8, 0, 0, 0, -PI / 2.0 + 0.1)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0, 2.6, side * 0.5), Vector3(0.13, 5.2, 0.13), "crane", Role.METAL)
	b.box(Vector3(0, 4.6, 0), Vector3(1.3, 1.1, 1.6), "slab")
	b.add_on(func() -> void:
		for side: float in [-1.0, 1.0]:
			b.box(Vector3(0, 2.2, side * 0.5), Vector3(0.13, 6.2, 0.13), "crane", Role.METAL)
		for y: float in [0.4, 1.8, 3.2]:
			b.box(Vector3(0, y, 0), Vector3(0.1, 0.1, 1.1), "crane", Role.METAL)
		b.box(Vector3(0, 5.2, 0), Vector3(0.16, 0.16, 1.7), "crane", Role.METAL))
	b.pop()
	b.tube(Vector3(0, 12, 0), Vector3(-9.6, 3.6, 0), 0.03, 0.03, "cable", Role.CABLE)
	b.tube(Vector3(0, 12, 0), Vector3(5, 9, 0), 0.03, 0.03, "cable", Role.CABLE)
	b.cable(Vector3(-4.5, 6.4, 0), Vector3(-4.3, 1.4, 0), 0.0, 0.03)
	b.box(Vector3(-4.3, 1.1, 0), Vector3(0.4, 0.6, 0.25), "rust", Role.METAL)
	b.add_on(func() -> void: b.box(Vector3(-4.3, 1.5, 0), Vector3(0.12, 0.35, 0.12), "rust", Role.METAL))
	b.pot(Vector3(-0.2, 8.5, 1), 0.9, 5)
	b.end_part()
	b.pop()

static func _mast(b: WardKit) -> void:
	const HEIGHT := 28.0
	const HALF := 0.75
	const STEP := 1.75
	for corner: Vector2 in CORNERS:
		b.box(Vector3(corner.x * HALF, HEIGHT / 2.0, corner.y * HALF), Vector3(0.17, HEIGHT, 0.17), "crane", Role.METAL)
	for i in roundi(HEIGHT / STEP):
		var y := i * STEP
		for side: float in [-1.0, 1.0]:
			b.tube(Vector3(-HALF, y, side * HALF), Vector3(HALF, y + STEP, side * HALF), 0.05, 0.05, "crane")
			b.tube(Vector3(side * HALF, y, -HALF), Vector3(side * HALF, y + STEP, HALF), 0.05, 0.05, "crane")
			b.box(Vector3(0, y, side * HALF), Vector3(HALF * 2.0, 0.08, 0.08), "crane", Role.METAL)
			b.box(Vector3(side * HALF, y, 0), Vector3(0.08, 0.08, HALF * 2.0), "crane", Role.METAL)

static func _jib(b: WardKit) -> void:
	const REACH := 17.0
	b.push(-0.5, 8.7, 0, 0, 0, PI / 2.0 + 0.52)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(0, REACH / 2.0, side * 0.5), Vector3(0.13, REACH, 0.13), "crane", Role.METAL)
	b.box(Vector3(-0.9, REACH / 2.0, 0), Vector3(0.13, REACH, 0.13), "crane", Role.METAL)
	b.add_on(func() -> void:
		for y: float in [4.75, 10.6]:
			b.box(Vector3(0, y, 0), Vector3(0.12, 0.12, 1.1), "crane", Role.METAL)
			b.box(Vector3(-0.45, y, 0), Vector3(0.9, 0.1, 0.1), "crane", Role.METAL))
	for i in 12:
		var y := i * 1.4
		for side: float in [-1.0, 1.0]:
			b.tube(Vector3(0, y, side * 0.5), Vector3(-0.9, y + 0.7, 0), 0.04, 0.04, "crane")
			b.tube(Vector3(-0.9, y + 0.7, 0), Vector3(0, y + 1.4, side * 0.5), 0.04, 0.04, "crane")
	b.pop()
