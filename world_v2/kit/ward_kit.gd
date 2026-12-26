class_name WardKit
extends WardMesher
# The ward's building pieces, made from the mesher's shapes: neon, plants, washing, tower fronts, roofs, walkways, ladders

const STOREY := 3.0
const FIRST_FLOOR := -0.9  # Floor k is at 3k - 0.9, so the water cuts through a storey
const DETAIL := 0.45
const PLANT_LUMPS := 4
const SHOP_SIGNS := ["BREAD", "TEA", "KEYS", "SOUP", "RICE", "TOOLS", "FISH", "ICE"]
const SHOP_NEON := ["nred", "namber", "npink", "njade"]
const WASHING_PAINTS := ["cloth1", "cloth2", "cloth3", "cloth4", "cloth5", "cloth1", "cloth3", "cloth1"]

enum Tube { STEADY, FAILING, DEAD }

const EXACT := {"exact": true}

var _shops := 0

# --- Neon ---

func neon(points: Array[Vector3], radius: float, paint: String, comes_on: float, state := Tube.STEADY) -> void:
	var random := comes_on * 0.78
	if state == Tube.DEAD:
		random = 0.96
	elif state == Tube.FAILING:
		random = 0.8 + comes_on * 0.12
	start(paint, Role.NEON, {"random": random})
	for i in points.size() - 1:
		tube(points[i], points[i + 1], radius, radius, paint, Role.NEON, {"sides": 5, "keep": true, "open": true, "exact": true})

# options: stack (letters downwards), dead and failing (letter numbers), comes_on, radius, gap, slick (machine-made), power
func neon_text(text: String, at: Vector3, height: float, paint: String, options := {}) -> void:
	var k := height / 6.0
	var radius: float = options.get("radius", maxf(0.036, height * 0.052))
	var comes_on: float = options.comes_on if options.has("comes_on") else rng.next() * 0.5
	var slick: bool = options.get("slick", false)
	var stack: bool = options.get("stack", false)
	for i in text.length():
		var corner := at + (Vector3(0, -i * height * 1.18, 0) if stack else Vector3(i * height * float(options.get("gap", 0.86)), 0, 0))
		var state := Tube.STEADY
		if i in options.get("dead", []):
			state = Tube.DEAD
		elif i in options.get("failing", []):
			state = Tube.FAILING
		var lean := 0.0 if slick else (rng.next() - 0.5) * 0.09
		for stroke: Array in WardGlyphs.STROKES.get(text[i], []):
			var bent: Array[Vector3] = []
			for j in range(0, stroke.size(), 2):
				var a := (float(stroke[j]) - 2.0) * k * 0.98
				var c := (float(stroke[j + 1]) - 3.0) * k
				var x := corner.x + 2.0 * k + a * cos(lean) - c * sin(lean) + (0.0 if slick else (rng.next() - 0.5) * k * 0.35)
				var y := corner.y + 3.0 * k + a * sin(lean) + c * cos(lean) + (0.0 if slick else (rng.next() - 0.5) * k * 0.35)
				bent.append(Vector3(x, y, corner.z + (0.0 if slick else rng.next() * 0.03)))
			neon(bent, radius, paint, comes_on, state)
		if state != Tube.DEAD:
			var power := (0.3 + height * 0.42) * (0.6 if state == Tube.FAILING else 1.0) * float(options.get("power", 1.0))
			glow(corner + Vector3(2.0 * k, 3.0 * k, 0.6), paint, power, comes_on)

# --- Greenery and washing ---

func plant(at: Vector3, size: float, seed_value := 1) -> void:
	var r := WardRng.new(seed_value * 91 + 7)
	for i in PLANT_LUMPS:
		var centre := at + Vector3((r.next() - 0.5) * size * 1.1, size * (0.25 + r.next() * 0.6), (r.next() - 0.5) * size * 0.8)
		var radii := Vector3(size * (0.25 + r.next() * 0.25), size * (0.25 + r.next() * 0.3), size * (0.25 + r.next() * 0.25))
		ball(centre, radii, "leaf1" if r.next() < 0.5 else "leaf2", Role.LEAF, {"lump": 0.35, "sides": 6, "sway": 0.12})

func pot(at: Vector3, size: float, seed_value: int) -> void:
	pillar(at, size * 0.28, size * 0.36, size * 0.55, "pot", Role.TANK, {"sides": 7})
	plant(at + Vector3(0, size * 0.5, 0), size, seed_value)

# bare: the stretch of line, from and to (0 to 1), left empty
func washing(a: Vector3, b: Vector3, sag: float, count: int, seed_value: int, bare := Vector2.ZERO) -> void:
	var r := WardRng.new(seed_value)
	cable(a, b, sag, 0.015, "rope", 10)
	var length := a.distance_to(b)
	var turn := -atan2(b.z - a.z, b.x - a.x)
	for i in count:
		var t := (i + 0.5 + (r.next() - 0.5) * 0.35) / count
		if bare != Vector2.ZERO and t > bare.x and t < bare.y:
			continue
		var at := along_cable(a, b, sag, t) - Vector3(0, 0.02, 0)
		var k := r.next()
		var kind := "shirt" if k < 0.36 else "trousers" if k < 0.55 else "sheet"
		var width := minf(length / count * 0.82, 0.7 + r.next() * 0.8) if kind == "sheet" else 0.75 + r.next() * 0.25
		var height := 0.7 + r.next() * 0.8 if kind == "sheet" else 0.8 if kind == "shirt" else 1.05
		cloth(at, width, height, r.pick(WASHING_PAINTS), {"kind": kind, "turn_y": turn})

# --- Tower fronts ---

# A tower face: local x runs along it from 0 to width, z points out. plan names the bays to fix ("floor,bay": kind).
# options: lit (drowned windows still lit), glow (share of windows lit)
func facade(width: float, lowest: int, highest: int, seed_value: int, plan := {}, options := {}) -> void:
	var r := WardRng.new(seed_value)
	var bays := roundi(width / 3.0)
	var bay_width := width / bays
	for k in range(lowest, highest + 1):
		var y := k * STOREY + FIRST_FLOOR
		box(Vector3(width / 2.0, y, 0.06), Vector3(width, 0.22, 0.3), "slab", Role.WALL, EXACT)
		for i in bays:
			var q := r.next()
			var key := "%d,%d" % [k, i]
			push((i + 0.5) * bay_width, y, 0)
			if k <= 0:
				_drowned_window(key in options.get("lit", []), q < 0.3)
			else:
				var kind: String = plan.get(key, _bay_kind(q))
				var lit: bool = plan.get(key, "") in ["shop", "rui"] or r.next() < float(options.get("glow", 0.42))
				_bay(kind, lit, r, seed_value, k, i, y)
			pop()
	for i in range(1, bays):
		if r.next() < 0.75:
			var x := i * bay_width + (r.next() - 0.5) * 0.2
			var top := highest * STOREY
			tube(Vector3(x, lowest * STOREY, 0.16), Vector3(x, top + 2.4, 0.16), 0.07, 0.07, "rust" if r.next() < 0.5 else "steel")
			if r.next() < 0.7:
				tube(Vector3(x + 0.2, -3, 0.14), Vector3(x + 0.2, top + 1.8, 0.14), 0.04, 0.04, "cable", Role.CABLE)

func _drowned_window(lit: bool, ledge: bool) -> void:
	box(Vector3(0, 1.45, 0.03), Vector3(1.7, 1.5, 0.12), "frame", Role.WALL, EXACT)
	_pane(Vector3(0, 1.45, 0.08), Vector3(1.45, 1.25, 0.08), lit)
	if ledge:
		box(Vector3(0.1, 0.4, 0.5), Vector3(2, 0.12, 1.1), "slab")

func _pane(at: Vector3, size: Vector3, lit: bool) -> void:
	box(at, size, "lit" if lit else "glass", Role.LIT if lit else Role.GLASS, EXACT)

static func _bay_kind(q: float) -> String:
	if q < 0.24:
		return "win"
	if q < 0.4:
		return "garden"
	if q < 0.54:
		return "cage"
	if q < 0.64:
		return "tank"
	if q < 0.78:
		return "wash"
	return "patch" if q < 0.88 else "shop"

func _bay(kind: String, lit: bool, r: WardRng, seed_value: int, k: int, i: int, y: float) -> void:
	match kind:
		"win": _window_bay(lit, r, seed_value, k, i)
		"garden": _garden_bay(lit, r, seed_value, k, i)
		"cage": _cage_bay(lit, r, k, i)
		"tank": _tank_bay(lit, r)
		"wash": _wash_bay(lit, r, seed_value, k, i)
		"patch": _patch_bay(lit, r)
		"door": _door_bay(r, k, i)
		"shop": _shop_bay(lit, y)
		"rui": _rui_bay(lit, y)

func _window(lit: bool, height := 1.3, width := 1.4, y := 1.5) -> void:
	box(Vector3(0, y, 0.04), Vector3(width + 0.28, height + 0.28, 0.16), "frame", Role.WOOD)
	_pane(Vector3(0, y, 0.1), Vector3(width, height, 0.1), lit)
	box(Vector3(0, y, 0.17), Vector3(0.07, height, 0.05), "frame", Role.WOOD)

func _balcony_rail(width: float, depth: float, paint: String) -> void:
	for side: float in [-1.0, 1.0]:
		box(Vector3(side * width / 2.0, 0.55, depth), Vector3(0.06, 1, 0.06), paint, Role.METAL)
	box(Vector3(0, 1.03, depth), Vector3(width, 0.07, 0.07), paint, Role.METAL)
	for e in range(1, 5):
		box(Vector3(-width / 2.0 + width * e / 5.0, 0.55, depth), Vector3(0.035, 1, 0.035), paint, Role.METAL)
	for side: float in [-1.0, 1.0]:
		box(Vector3(side * width / 2.0, 1.03, depth / 2.0), Vector3(0.06, 0.06, depth), paint, Role.METAL)

func _balcony_slab(width: float, depth: float) -> void:
	box(Vector3(0, 0.02, depth / 2.0), Vector3(width, 0.16, depth), "slab")
	for side: float in [-1.0, 1.0]:
		tube(Vector3(side * width * 0.35, -0.55, 0.05), Vector3(side * width * 0.35, -0.05, depth * 0.8), 0.04, 0.04, "rust")

func _window_bay(lit: bool, r: WardRng, seed_value: int, k: int, i: int) -> void:
	_window(lit)
	box(Vector3(0, 0.72, 0.22), Vector3(1.8, 0.1, 0.4), "slab")
	if r.next() < 0.6 * DETAIL:
		box(Vector3(0.95, 0.95, 0.4), Vector3(0.75, 0.55, 0.55), "tank2", Role.METAL)
		box(Vector3(0.95, 0.95, 0.69), Vector3(0.4, 0.4, 0.04), "steel", Role.METAL)
	if r.next() < 0.5:
		for e in 3:
			pot(Vector3(-0.5 + e * 0.42, 0.77, 0.28), 0.36, seed_value + i * 9 + e + k)
	if r.next() < 0.4:
		box(Vector3(-1.05, 1.5, 0.22), Vector3(0.5, 1.35, 0.06), "sheet1" if r.next() < 0.5 else "cabin2", Role.WOOD, {"turn_y": -0.5})

func _garden_bay(lit: bool, r: WardRng, seed_value: int, k: int, i: int) -> void:
	_window(lit, 2.0, 1.1, 1.15)
	_balcony_slab(2.6, 1.4)
	_balcony_rail(2.5, 1.35, "steel")
	for e in 4:
		pot(Vector3(-0.95 + e * 0.62, 0.1, 1.05), 0.75 + r.next() * 0.35, seed_value + e * 3 + k * 7 + i)
	plant(Vector3(-1, 0.9, 1.45), 0.7, seed_value + k)
	plant(Vector3(0.9, -0.5, 1.45), 0.6, seed_value + k + 5)
	add_on(func() -> void: tube(Vector3(0.9, 0.1, 1.38), Vector3(0.9, -0.45, 1.45), 0.03, 0.03, "wood2", Role.WOOD))
	var has_cane := r.next() < 0.6
	if has_cane:
		_cane()
	if r.next() < 0.7:
		plant(Vector3(1.1, 1.5, 0.9), 0.8, seed_value + k + 9)
		if not has_cane:
			add_on(_cane)

# Something for a climber to climb
func _cane() -> void:
	tube(Vector3(1.1, 0.1, 0.9), Vector3(1.1, 2.3, 0.9), 0.03, 0.03, "wood", Role.WOOD)

func _cage_bay(lit: bool, r: WardRng, k: int, i: int) -> void:
	var depth := 1.3 + r.next() * 0.5
	box(Vector3(0, 1.3, depth / 2.0), Vector3(2.5, 2.4, depth), r.pick(["sheet1", "sheet2", "sheet3"]), Role.SHEET)
	box(Vector3(0, 0.62, depth + 0.04), Vector3(2.45, 0.95, 0.07), r.pick(["sheet2", "sheet3", "tarp1"]), Role.SHEET)
	box(Vector3(-0.05, 1.72, depth + 0.03), Vector3(2, 0.95, 0.1), "frame", Role.WOOD)
	_pane(Vector3(-0.05, 1.72, depth + 0.08), Vector3(1.8, 0.78, 0.06), lit)
	for e in range(-1, 2):
		box(Vector3(e * 0.45 - 0.05, 1.72, depth + 0.13), Vector3(0.05, 0.8, 0.04), "frame", Role.WOOD)
	box(Vector3(0, 2.6, depth / 2.0 + 0.15), Vector3(2.8, 0.09, depth + 0.5), "rust", Role.SHEET, {"turn_x": 0.1})
	for side: float in [-1.0, 1.0]:
		tube(Vector3(side, -0.6, 0.05), Vector3(side, 0.1, depth * 0.9), 0.05, 0.05, "rust")
	if r.next() < 0.5:
		pot(Vector3(0.8, 2.68, depth * 0.6), 0.6, k + i)

func _tank_bay(lit: bool, r: WardRng) -> void:
	_balcony_slab(2.4, 1.3)
	_balcony_rail(2.3, 1.25, "rust")
	_window(lit, 1.2, 0.9, 1.6)
	pillar(Vector3(0.55, 0.1, 0.75), 0.5, 0.5, 1.35, "tank" if r.next() < 0.6 else "tank2", Role.TANK, {"sides": 10})
	pillar(Vector3(0.55, 1.45, 0.75), 0.52, 0.16, 0.18, "tank2", Role.TANK, {"sides": 10})
	tube(Vector3(0.55, 1.2, 0.3), Vector3(0.55, 3, 0.1), 0.045, 0.045, "tank2")
	box(Vector3(-0.7, 0.4, 0.8), Vector3(0.7, 0.6, 0.6), "wood", Role.WOOD)
	box(Vector3(-0.7, 0.85, 0.8), Vector3(0.5, 0.3, 0.4), "sheet2", Role.WOOD)

func _wash_bay(lit: bool, r: WardRng, seed_value: int, k: int, i: int) -> void:
	_window(lit, 1.2, 1.2, 1.5)
	for side: float in [-1.0, 1.0]:
		tube(Vector3(side * 1.2, 2.1, 0), Vector3(side * 1.2, 2.25, 1.3), 0.03, 0.03, "steel")
	washing(Vector3(-1.2, 2.24, 1.25), Vector3(1.2, 2.24, 1.25), 0.06, 3, seed_value + k * 13 + i)
	if r.next() < 0.5:
		washing(Vector3(-1.2, 2.18, 0.75), Vector3(1.2, 2.18, 0.75), 0.05, 3, seed_value + k * 17 + i + 4)
	_balcony_slab(2.3, 0.7)

func _patch_bay(lit: bool, r: WardRng) -> void:
	box(Vector3(-0.5, 1.4, 0.12), Vector3(1.5, 2.1, 0.08), "sheet1", Role.SHEET, {"turn_z": 0.03})
	box(Vector3(0.75, 1.2, 0.16), Vector3(1.1, 1.6, 0.08), "sheet2", Role.SHEET, {"turn_z": -0.04})
	box(Vector3(0.2, 2.2, 0.2), Vector3(1.3, 0.7, 0.07), "sheet3", Role.SHEET)
	if r.next() < 0.7:
		_pane(Vector3(-0.5, 1.5, 0.18), Vector3(0.7, 0.7, 0.06), lit)
	add_on(func() -> void:
		for y: float in [0.75, 1.9]:
			box(Vector3(0.05, y, 0.06), Vector3(2.3, 0.12, 0.14), "wood2", Role.WOOD)
		box(Vector3(0.2, 2.3, 0.1), Vector3(1.2, 0.12, 0.2), "wood2", Role.WOOD))

func _door_bay(r: WardRng, k: int, i: int) -> void:
	box(Vector3(0, 1.15, 0.05), Vector3(1.35, 2.25, 0.2), "frame", Role.WOOD)
	_pane(Vector3(0, 1.1, 0.12), Vector3(1.05, 2, 0.12), true)
	box(Vector3(-0.88, 1.08, 0.42), Vector3(0.95, 2, 0.07), r.pick(["cabin2", "cloth2", "tarp2"]), Role.WOOD, {"turn_y": -0.9})
	box(Vector3(0, 2.42, 0.5), Vector3(1.9, 0.08, 1.1), "tarp1", Role.SHEET, {"turn_x": 0.25})
	box(Vector3(0, 0.1, 0.45), Vector3(1.3, 0.2, 0.7), "wood", Role.WOOD)
	pot(Vector3(1, 0.05, 0.45), 0.7, k * 3 + i)
	lamp(Vector3(0.75, 2.1, 0.4), 0.11)
	cloth(Vector3(0.28, 2.1, 0.24), 0.5, 1.6, "cloth2", {"sway": 0.4})
	add_on(func() -> void:
		tube(Vector3(0.75, 2.2, 0.4), Vector3(0.75, 2.45, 0.4), 0.015, 0.015, "rope")
		for side: float in [-1.0, 1.0]:
			tube(Vector3(side * 0.85, 1.95, 0.02), Vector3(side * 0.85, 2.3, 0.85), 0.03, 0.03, "rust"))

func _shop_bay(lit: bool, y: float) -> void:
	_balcony_slab(2.8, 1.6)
	_shop_front(lit, y)

func _shop_front(lit: bool, y: float) -> void:
	_window(lit, 1.7, 2.0, 1.45)
	box(Vector3(0, 0.6, 1.45), Vector3(2.6, 0.95, 0.35), "wood", Role.WOOD)
	box(Vector3(0, 1.1, 1.45), Vector3(2.7, 0.08, 0.6), "wood2", Role.WOOD)
	for e in 5:
		box(Vector3(-1 + e * 0.5, 1.28, 1.45), Vector3(0.38, 0.26, 0.4), ["cloth4", "cloth2", "leaf2", "cloth1", "tarp2"][e], Role.TANK)
	for e in 6:
		box(Vector3((e - 2.5) * 0.5, 2.42, 1.25), Vector3(0.48, 0.06, 1.7), "cloth1" if e % 2 else "tarp2", Role.CLOTH, {"turn_x": 0.32})
	for side: float in [-1.0, 1.0]:
		box(Vector3(side * 1.3, 1.3, 1.5), Vector3(0.07, 2.3, 0.07), "wood2", Role.WOOD)
	lamp(Vector3(-0.7, 1.95, 1.6), 0.14, "lamp", 1.6)
	lamp(Vector3(0.75, 1.9, 1.6), 0.12)
	if y < 20.0:
		_shop_sign()
	for e in 3:
		tube(Vector3(-0.2 + e * 0.25, 2.1, 1.7), Vector3(-0.2 + e * 0.25, 1.75, 1.7), 0.05, 0.03, ["cloth2", "leaf1", "cloth4"][e], Role.TANK)
	add_on(_shop_fixings.bind(y < 20.0))

# Auntie Rui's stall. She stands behind the middle of the counter, so nothing hangs or is stacked in front of her
func _rui_bay(lit: bool, y: float) -> void:
	const TOP := 1.14
	const FRONT := 1.625
	_balcony_slab(2.8, 1.6)
	mute(_shop_front.bind(lit, y))
	add_on(func() -> void:
		box(Vector3(0, 1.3, 0.09), Vector3(2.5, 2.3, 0.1), "wood", Role.WOOD, EXACT)
		for e in 9:
			box(Vector3(-1.2 + e * 0.3, 1.3, 0.15), Vector3(0.03, 2.3, 0.03), "wood2", Role.WOOD, EXACT)
		WardPeriod.stripes(self, Vector3(0, 1.98, 0.18), 2.5, 0.13)
		box(Vector3(-0.86, 1.4, 0.17), Vector3(0.5, 0.62, 0.05), "lit", Role.LIT, {"exact": true, "random": 0.1})
		box(Vector3(0.85, 1.42, 0.27), Vector3(0.7, 0.04, 0.26), "wood2", Role.WOOD, EXACT)
		for e in 4:
			WardPeriod.tin(self, Vector3(0.6 + e * 0.17, 1.44, 0.27), 0.065, 0.16, ["cloth4", "sheet1", "cloth2", "cloth4"][e])
		box(Vector3(0, 0.6, 1.45), Vector3(2.3, 0.95, 0.35), "wood", Role.WOOD, EXACT)
		for side: float in [-1.0, 1.0]:
			pillar(Vector3(side * 1.15, 0.125, 1.45), 0.175, 0.175, 0.95, "wood", Role.WOOD, {"sides": 14, "exact": true, "joined": true})
		WardPeriod.stripes(self, Vector3(0, 0.78, FRONT + 0.006), 2.3, 0.16)
		box(Vector3(0, 1.1, 1.45), Vector3(2.3, 0.08, 0.6), "frame", Role.WOOD, EXACT)
		for side: float in [-1.0, 1.0]:
			pillar(Vector3(side * 1.15, 1.06, 1.45), 0.3, 0.3, 0.08, "frame", Role.WOOD, {"sides": 16, "exact": true, "joined": true})
		for side: float in [-1.0, 1.0]:
			box(Vector3(side * 1.3, 1.3, 1.5), Vector3(0.07, 2.3, 0.07), "wood2", Role.WOOD)
			tube(Vector3(side * 1.3, 2.2, 1.5), Vector3(side * 1.3, 2.16, 2.03), 0.025, 0.025, "funnel", Role.METAL)
		WardPeriod.tin_stack(self, Vector3(-0.98, TOP, 1.42), 3, ["cloth2", "cloth4", "sheet1"])
		WardPeriod.bowls(self, Vector3(-0.52, TOP, 1.5), 4)
		WardPeriod.tub(self, Vector3(0.52, TOP, 1.5), 0.11, "sheet1")
		WardPeriod.telly(self, Vector3(0.95, TOP, 1.42), 0.34)
		WardPeriod.awning(self, Vector3(0, 2.7, 0.35), 2.9, 1.72, 0.52)
		box(Vector3(0, 2.63, 0.27), Vector3(2.9, 0.09, 0.5), "wood2", Role.WOOD)
		box(Vector3(0, 2.27, 1.5), Vector3(2.7, 0.09, 0.09), "wood2", Role.WOOD)
		WardPeriod.globe(self, Vector3(-0.82, 1.98, 1.5), 0.12, 2.27, "lamp", 0.7)
		WardPeriod.globe(self, Vector3(0.82, 1.98, 1.5), 0.12, 2.27, "lamp", 0.7)
		_rui_sign())

func _rui_sign() -> void:
	const AT := Vector3(0, 3.02, 1.98)
	box(AT, Vector3(2.0, 0.84, 0.08), "wood2", Role.WOOD, EXACT)
	for side: float in [-1.0, 1.0]:
		var end := AT + Vector3(side, 0, 0)
		tube(end - Vector3(0, 0, 0.04), end + Vector3(0, 0, 0.04), 0.42, 0.42, "wood2", Role.WOOD, {"sides": 20, "exact": true, "joined": true})
	for side: float in [-1.0, 1.0]:
		tube(Vector3(side, 3.2, 0.0), Vector3(side, 3.2, 1.97), 0.035, 0.035, "steel")
		tube(Vector3(side, 3.75, 0.0), Vector3(side, 3.22, 1.2), 0.03, 0.03, "steel")
	WardPeriod.lettering(self, "RUI'S", AT + Vector3(0, -0.13, 0.12), 0.44, "ncream", "cloth2")
	WardPeriod.lettering(self, "NOODLES", AT + Vector3(0, -0.36, 0.09), 0.17, "namber", "nboard")

# The beam the awning rests on, the batten at its back, cords for all that hangs from it and arms for the sign
func _shop_fixings(has_sign: bool) -> void:
	box(Vector3(0, 2.27, 1.5), Vector3(2.7, 0.09, 0.09), "wood2", Role.WOOD)
	box(Vector3(0, 2.63, 0.27), Vector3(2.9, 0.09, 0.5), "wood2", Role.WOOD)
	for at: Vector3 in [Vector3(-0.7, 2.05, 1.6), Vector3(0.75, 1.98, 1.6), Vector3(-0.2, 2.08, 1.7), Vector3(0.05, 2.08, 1.7), Vector3(0.3, 2.08, 1.7)]:
		tube(at, Vector3(at.x, 2.27, 1.52), 0.015, 0.015, "rope", Role.METAL)
	if has_sign:
		for side: float in [-1.0, 1.0]:
			tube(Vector3(side, 3.2, 0.0), Vector3(side, 3.2, 1.97), 0.035, 0.035, "steel")
			tube(Vector3(side, 3.75, 0.0), Vector3(side, 3.22, 1.2), 0.03, 0.03, "steel")

func _shop_sign() -> void:
	const HEIGHT := 0.62
	var word: String = SHOP_SIGNS[_shops % SHOP_SIGNS.size()]
	var fault := _shops % 3
	box(Vector3(0, 3.0, 1.98), Vector3(2.7, 0.86, 0.07), "nboard", Role.WOOD)
	neon_text(word, Vector3(-word.length() * HEIGHT * 0.42 + 0.06, 2.7, 2.06), HEIGHT, SHOP_NEON[_shops % SHOP_NEON.size()],
		{"dead": [word.length() - 1] if fault == 1 else [], "failing": [1] if fault == 2 else []})
	_shops += 1

# --- Roofs ---

# A roof at height y over x 0..width, z 0..-depth. options: tanks, solar, huts, masts, trees (lists of placings)
func roof(width: float, depth: float, y: float, seed_value: int, options := {}) -> void:
	var r := WardRng.new(seed_value)
	box(Vector3(width / 2.0, y + 0.35, -0.12), Vector3(width, 0.7, 0.24), "slab")
	box(Vector3(width / 2.0, y + 0.35, -depth + 0.12), Vector3(width, 0.7, 0.24), "slab")
	box(Vector3(0.12, y + 0.35, -depth / 2.0), Vector3(0.24, 0.7, depth), "slab")
	box(Vector3(width - 0.12, y + 0.35, -depth / 2.0), Vector3(0.24, 0.7, depth), "slab")
	for tank: Array in options.get("tanks", []):
		roof_tank(Vector3(tank[0], y, tank[1]), tank[2], r)
	for row: Array in options.get("solar", []):
		for i: int in row[2]:
			box(Vector3(row[0] + i * 1.5, y + 1.15, row[1]), Vector3(1.35, 0.07, 1.9), "panel", Role.PANEL, {"turn_x": 0.6})
			box(Vector3(row[0] + i * 1.5, y + 0.55, row[1] - 0.5), Vector3(0.07, 1.1, 0.07), "steel", Role.METAL)
			add_on(_panel_legs.bind(Vector3(row[0] + i * 1.5, y, row[1])))
	for hut: Array in options.get("huts", []):
		var at := Vector3(hut[0], y, hut[1])
		var w: float = hut[2]
		var h: float = hut[3]
		box(at + Vector3(0, h / 2.0, 0), Vector3(w, h, w * 0.8), hut[4], Role.SHEET)
		box(at + Vector3(0, h + 0.08, 0), Vector3(w + 0.6, 0.14, w * 0.8 + 0.6), "rust", Role.SHEET, {"turn_z": 0.06})
		_pane(at + Vector3(0, h * 0.5, w * 0.4 + 0.05), Vector3(0.9, 0.9, 0.08), true)
	for mast: Array in options.get("masts", []):
		var h: float = mast[2]
		pillar(Vector3(mast[0], y, mast[1]), 0.06, 0.03, h, "steel")
		for i in 3:
			box(Vector3(mast[0], y + h * (0.6 + i * 0.16), mast[1]), Vector3(1.1 - 0.3 * i, 0.04, 0.04), "steel", Role.METAL)
	for tree: Array in options.get("trees", []):
		var at := Vector3(tree[0], y, tree[1])
		var s: float = tree[2]
		box(at + Vector3(0, 0.4, 0), Vector3(s * 0.9, 0.7, s * 0.9), "wood", Role.WOOD)
		tube(at + Vector3(0, 0.7, 0), at + Vector3(0.1, s * 1.2, 0), 0.09, 0.06, "wood2", Role.WOOD)
		for i in 4:
			plant(at + Vector3((r.next() - 0.5) * s, s * (0.9 + r.next() * 0.5), (r.next() - 0.5) * s * 0.6), s * 0.8, seed_value + i)

func _panel_legs(at: Vector3) -> void:
	for side: float in [-0.5, 0.5]:
		box(at + Vector3(side, 0.75, -0.5), Vector3(0.07, 1.5, 0.07), "steel", Role.METAL)
		box(at + Vector3(side, 0.38, 0.6), Vector3(0.07, 0.76, 0.07), "steel", Role.METAL)

# Draws on one wall of a building whose front left corner is here, given how wide that wall is
func on_side(size: Vector3, side: int, draw: Callable) -> void:
	var from: Vector3 = [Vector3.ZERO, Vector3(size.x, 0, 0), Vector3(size.x, 0, -size.z), Vector3(0, 0, -size.z)][side]
	push(from.x, 0, from.z, side * PI / 2.0)
	draw.call(size.x if side % 2 == 0 else size.z)
	pop()

# Its pipe runs down the building's front, at z = 0
func roof_tank(at: Vector3, s: float, r: WardRng) -> void:
	for leg: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		box(at + Vector3(leg.x * s * 0.65, s * 0.5, leg.y * s * 0.65), Vector3(0.12, s, 0.12), "rust", Role.METAL)
	box(at + Vector3(0, s, 0), Vector3(s * 2.0, 0.14, s * 2.0), "wood", Role.WOOD)
	pillar(at + Vector3(0, s + 0.07, 0), s * 0.88, s * 0.84, s * 1.7, "tank" if r.next() < 0.5 else "tank2", Role.TANK, {"sides": 12})
	pillar(at + Vector3(0, s * 2.75, 0), s * 0.95, 0.08, s * 0.5, "rust", Role.SHEET, {"sides": 12})
	for t: float in [0.4, 1.1]:
		pillar(at + Vector3(0, s + t * s, 0), s * 0.92, s * 0.92, 0.07, "rust", Role.METAL, {"sides": 12})
	tube(at + Vector3(s * 0.5, s, s * 0.6), Vector3(at.x + s * 0.5, at.y - 1.5, 0.15), 0.05, 0.05, "steel")

# --- Walkways ---

# A walkway of whatever turned up. options: sag, truss, bare_side (-1 or 1, no rail there), panels (share of bays with a panel),
# gates (openings in the rails: [side, from, to] in metres along), closed (which ends have a rail across: 0 the start, 1 the end)
func walkway(a: Vector3, b: Vector3, width: float, seed_value: int, options := {}) -> void:
	var r := WardRng.new(seed_value)
	var length := Vector2(b.x - a.x, b.z - a.z).length()
	var bays := maxi(2, roundi(length / 2.1))
	var turn := -atan2(b.z - a.z, b.x - a.x)
	var sag: float = options.get("sag", 0.25)
	var bay := length / bays
	for i in bays:
		var p := along_cable(a, b, sag, float(i) / bays)
		var q := along_cable(a, b, sag, float(i + 1) / bays)
		var middle := p.lerp(q, 0.5)
		var k := r.next()
		push(middle.x, middle.y, middle.z, turn, 0, atan2(q.y - p.y, bay))
		_walkway_deck(k, bay, width * (0.9 + r.next() * 0.25), r)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0, -0.16, side * width * 0.4), Vector3(bay * 1.02, 0.16, 0.1), "rust", Role.METAL)
		if options.get("truss", false):
			for side: float in [-1.0, 1.0]:
				var z := side * width * 0.35
				tube(Vector3(-bay / 2.0, -0.95, z), Vector3(bay / 2.0, -0.95, z), 0.04, 0.04, "rust")
				tube(Vector3(-bay / 2.0, -0.95, z), Vector3(0, -0.2, z), 0.03, 0.03, "rust")
				tube(Vector3(0, -0.2, z), Vector3(bay / 2.0, -0.95, z), 0.03, 0.03, "rust")
		var rail := r.next()
		for side: float in [-1.0, 1.0]:
			if options.get("bare_side", 0.0) != side:
				_rail_with_gates(rail, side, width * 0.48, bay, i * bay, options, r)
		if i == 0 and 0 in options.get("closed", []):
			add_on(_end_rail.bind(-bay / 2.0 + 0.04, width))
		if i == bays - 1 and 1 in options.get("closed", []):
			add_on(_end_rail.bind(bay / 2.0 - 0.04, width))
		pop()

func _rail_with_gates(kind: float, side: float, out: float, bay: float, along: float, options: Dictionary, r: WardRng) -> void:
	const POST := 0.2
	var stretches := [Vector2(along, along + bay)]
	for gate: Array in options.get("gates", []):
		if gate[0] != side:
			continue
		var left := []
		for stretch: Vector2 in stretches:
			if gate[1] >= stretch.y or gate[2] <= stretch.x:
				left.append(stretch)
				continue
			if gate[1] - stretch.x > POST:
				left.append(Vector2(stretch.x, gate[1]))
			if stretch.y - gate[2] > POST:
				left.append(Vector2(gate[2], stretch.y))
		stretches = left
	var whole := func() -> void: _walkway_rail(kind, side * out, bay, options.get("panels", 0.35), r)
	if stretches == [Vector2(along, along + bay)]:
		whole.call()
		return
	mute(whole)
	for stretch: Vector2 in stretches:
		add_on(_short_rail.bind(stretch.x - along - bay / 2.0, stretch.y - along - bay / 2.0, side * out, kind))

# What's left of a rail beside a gate, with a post at each end
func _short_rail(from: float, to: float, z: float, kind: float) -> void:
	for x: float in [from + 0.04, to - 0.04]:
		box(Vector3(x, 0.52, z), Vector3(0.07, 1.05, 0.07), "wood2", Role.METAL)
	for y: float in [0.55, 1.02]:
		box(Vector3((from + to) / 2.0, y, z), Vector3(to - from, 0.06, 0.06), "steel" if kind < 0.5 else "wood", Role.METAL)

func _end_rail(x: float, width: float) -> void:
	for side: float in [-1.0, 1.0]:
		box(Vector3(x, 0.52, side * width * 0.48), Vector3(0.08, 1.08, 0.08), "wood2", Role.METAL)
	for y: float in [0.3, 0.66, 1.02]:
		box(Vector3(x, y, 0), Vector3(0.06, 0.07, width), "wood", Role.METAL)

func _walkway_deck(k: float, bay: float, width: float, r: WardRng) -> void:
	if k < 0.42:
		for e in 6:
			box(Vector3(-bay / 2.0 + (e + 0.5) * bay / 6.0, (r.next() - 0.5) * 0.03, (r.next() - 0.5) * 0.08),
				Vector3(bay / 6.0 * 0.86, 0.09, width), "wood" if r.next() < 0.5 else "wood2", Role.WOOD)
	elif k < 0.75:
		box(Vector3.ZERO, Vector3(bay * 0.99, 0.12, width), r.pick(["steel", "rust", "sheet1"]), Role.SHEET)
	else:
		box(Vector3(0, 0.02, 0), Vector3(bay * 0.98, 0.2, width), r.pick(["sheet2", "sheet3", "cabin2"]), Role.SHEET)

func _walkway_rail(kind: float, z: float, bay: float, panels: float, r: WardRng) -> void:
	box(Vector3(-bay / 2.0 + 0.05, 0.52, z), Vector3(0.07, 1.05, 0.07), "steel" if r.next() < 0.5 else "wood2", Role.METAL)
	box(Vector3(0, 1.02, z), Vector3(bay, 0.06, 0.06), "steel" if kind < 0.5 else "wood", Role.METAL)
	if kind < panels:
		box(Vector3(0, 0.55, z), Vector3(bay * 0.92, 0.55, 0.04), r.pick(["sheet1", "tarp2", "sheet3", "cloth3"]), Role.SHEET)
	elif kind < 0.7:
		tube(Vector3(-bay / 2.0, 0.15, z), Vector3(bay / 2.0, 0.95, z), 0.02, 0.02, "steel")
		tube(Vector3(-bay / 2.0, 0.95, z), Vector3(bay / 2.0, 0.15, z), 0.02, 0.02, "steel")
	else:
		box(Vector3(0, 0.55, z), Vector3(bay, 0.05, 0.04), "steel", Role.METAL)

func ladder(a: Vector3, b: Vector3, width := 0.6) -> void:
	var rungs := roundi(a.distance_to(b) / 0.38)
	var along := b - a
	var side := Vector3(0, 0, width / 2.0) if absf(along.x) > absf(along.z) else Vector3(width / 2.0, 0, 0)
	for s: float in [-1.0, 1.0]:
		tube(a + side * s, b + side * s, 0.04, 0.04, "steel")
	for i in range(1, rungs):
		var p := a.lerp(b, float(i) / rungs)
		tube(p - side, p + side, 0.03, 0.03, "steel")
