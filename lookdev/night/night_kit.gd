class_name NightKit
extends WardKit
# Builds the flooded ward from NightMap's data: plain blocks, the home towers, the expressway and the city round it

const CHUNK := 250.0
const SEEN_DOWN_TO := -15.0
const AWASH := 0.45  # A roof level with the water draws as one sheet of foam, so none is
const WALLS := ["wallA", "wallB", "wallC", "slab", "sheet2", "tarp3", "hull2"]
const DEAD_LAMP_EVERY := 7
const WARNING_EVERY := 21

var map: NightMap

func _init(night_map: NightMap) -> void:
	super(1974)
	map = night_map

func build() -> void:
	for building: Dictionary in map.data.buildings:
		if building.top > SEEN_DOWN_TO:
			_building(building)
	_washing_lines()
	_expressway()
	_walls()
	_shrine()
	_home()
	_lantern()
	_city()

func _in_chunk(prefix: String, p: Vector2, draw: Callable) -> void:
	begin_part("%s_%d_%d" % [prefix, floori(p.x / CHUNK), floori(p.y / CHUNK)])
	draw.call()
	end_part()

# --- Blocks ---

func block(shape: PackedVector2Array, bottom: float, top: float, paint: String, role := Role.WALL) -> void:
	start(paint, role)
	var rim := []
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var along := a.distance_to(b)
		var out := Vector3(b.y - a.y, 0, a.x - b.x).normalized()
		quad(vertex(Vector3(a.x, bottom, a.y), out, 0, 0, along, top - bottom), vertex(Vector3(b.x, bottom, b.y), out, along, 0, along, top - bottom),
			vertex(Vector3(b.x, top, b.y), out, along, top - bottom, along, top - bottom), vertex(Vector3(a.x, top, a.y), out, 0, top - bottom, along, top - bottom))
	for p in shape:
		rim.append(vertex(Vector3(p.x, top, p.y), Vector3.UP, p.x, p.y))
	var corners := Geometry2D.triangulate_polygon(shape)
	for i in range(0, corners.size(), 3):
		triangle(rim[corners[i]], rim[corners[i + 1]], rim[corners[i + 2]])

static func middle(shape: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for p in shape:
		sum += p
	return sum / shape.size()

func _building(building: Dictionary) -> void:
	var shape := NightMap.shape_of(building.shape)
	var centre := middle(shape)
	var top: float = building.top
	if absf(top) < AWASH:
		top = AWASH if top > 0.0 else -AWASH
	_in_chunk("ward", centre, func() -> void:
		block(shape, minf(top, 0.0) - 6.0, top, rng.pick(WALLS))
		if top > -NightMap.DRAUGHT and Geometry2D.is_point_in_polygon(centre, shape):
			_on_the_roof(centre, top)
		if top > 1.8:
			_windows(shape, top, building.kind == "wash"))

# Whatever a roof had on it still stands out of the water, so a sunk one shows
func _on_the_roof(at: Vector2, top: float) -> void:
	var q := rng.next()
	var turn := rng.next() * TAU
	push(at.x, top, at.y, turn)
	if q < 0.4:
		box(Vector3(0, 1.3, 0), Vector3(2.6, 2.6 - minf(top, 0.0), 2.2), rng.pick(WALLS))
		box(Vector3(0, 2.7 - minf(top, 0.0) * 0.5, 0), Vector3(3.0, 0.16, 2.6), "rust", Role.SHEET)
	elif q < 0.7:
		_roof_tank(Vector3.ZERO, 1.0, rng)
	if q > 0.55 or q < 0.15:
		pillar(Vector3(1.8, 0, 0.8), 0.07, 0.04, 5.0, "steel")
		for i in 3:
			box(Vector3(1.8, 3.6 + i * 0.6, 0.8), Vector3(1.5 - i * 0.35, 0.05, 0.05), "steel", Role.METAL)
	pop()

func _windows(shape: PackedVector2Array, top: float, lived_in: bool) -> void:
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var along := a.distance_to(b)
		if along < 3.0:
			continue
		var out := Vector2(b.y - a.y, a.x - b.x).normalized()
		var bays := floori(along / 2.8)
		for bay in bays:
			var at := a.lerp(b, (bay + 0.5) / bays)
			for floor_y in range(0, ceili((top - 1.6) / 3.0)):
				push(at.x, top - 1.7 - floor_y * 3.0, at.y, atan2(out.x, out.y))
				box(Vector3(0, 0, 0.03), Vector3(1.6, 1.4, 0.14), "frame", Role.WALL, EXACT)
				_pane(Vector3(0, 0, 0.08), Vector3(1.3, 1.1, 0.12), rng.next() < (0.04 if lived_in else 0.01))
				pop()

# --- Washline ---

func _washing_lines() -> void:
	var roofs: Array[Vector3] = []
	for building: Dictionary in map.data.buildings:
		if building.kind == "wash" and building.top > 1.0:
			var at := middle(NightMap.shape_of(building.shape))
			roofs.append(Vector3(at.x, building.top, at.y))
	for i in roofs.size():
		for j in range(i + 1, roofs.size()):
			var a := roofs[i] + Vector3(0, 2.6, 0)
			var b := roofs[j] + Vector3(0, 2.6, 0)
			if a.distance_to(b) > 34.0 or _crosses_open_water(a, b):
				continue
			_in_chunk("washing", Vector2(a.x, a.z), func() -> void:
				for end: Vector3 in [a, b]:
					pillar(end - Vector3(0, 2.6, 0), 0.08, 0.06, 2.8, "wood2", Role.WOOD)
				washing(a, b, 0.7, int(a.distance_to(b) / 1.5), i * 31 + j))

func _crosses_open_water(a: Vector3, b: Vector3) -> bool:
	for i in 12:
		var at := a.lerp(b, (i + 0.5) / 12.0)
		if map.clearance(Vector2(at.x, at.z)) > WardPlaces.HULL_RADIUS:
			return true
	return false

func _lantern() -> void:
	var at := NightMap.LANTERN
	begin_part("lantern")
	push(at.x, 0, at.y)
	pillar(Vector3(0, -0.4, 0), 1.0, 0.9, 1.0, "hull", Role.TANK, {"sides": 12})
	pillar(Vector3(0, 0.6, 0), 0.2, 0.12, 12.9, "steel")
	box(Vector3(0.6, 13.3, 0), Vector3(1.7, 0.12, 0.12), "steel", Role.METAL)
	pop()
	end_part()
	begin_part("lantern_lamp")
	pillar(Vector3(0, -0.8, 0), 0.05, 0.05, 0.8, "steel")
	pillar(Vector3(0, -0.85, 0), 0.6, 0.45, 0.15, "steel", Role.METAL, {"sides": 10})  # No plate below: it hid the light when the lamp swung
	ball(Vector3(0, -1.9, 0), Vector3(1.05, 1.2, 1.05), "njade", Role.NEON, {"sides": 12, "random": 0.05})
	end_part()

# --- Barriers ---

func _expressway() -> void:
	for ring: Array in map.data.deck_shows:
		var shape := NightMap.shape_of(ring)
		_in_chunk("road", middle(shape), _deck.bind(shape))
	for kind: String in ["deck_under", "jam"]:
		for ring: Array in map.data[kind]:
			var shape := NightMap.shape_of(ring)
			_in_chunk("road", middle(shape), block.bind(shape, -2.2, -0.35, "slab"))
	for ring: Array in map.data.slabs:
		var shape := NightMap.shape_of(ring)
		_in_chunk("road", middle(shape), block.bind(shape, -2.0, 0.4 + rng.next() * 2.4, rng.pick(["slab", "rust", "sheet2", "wallC"])))
	var fly: Array = map.data.fly
	for i in fly.size() - 1:
		if fly[i][2] == 0 and rng.next() < 0.8:
			_in_chunk("road", NightMap.point(fly[i]), _broken_rail.bind(NightMap.point(fly[i]), NightMap.point(fly[i + 1])))
	for i in range(0, fly.size() - 1, DEAD_LAMP_EVERY):
		var at := NightMap.point(fly[i])
		var along := (NightMap.point(fly[i + 1]) - at).normalized()
		_in_chunk("road", at, _street_lamp.bind(at, along, i % WARNING_EVERY == 0))

func _deck(shape: PackedVector2Array) -> void:
	block(shape, -1.5, 1.1, "slab")
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var side := (b - a).normalized()
		var at := (a + b) * 0.5 - Vector2(side.y, -side.x) * 0.3
		box(Vector3(at.x, 1.5, at.y), Vector3(a.distance_to(b), 0.8, 0.3), "wallB", Role.WALL, {"exact": true, "turn_y": -side.angle()})

# Where the road is just under, its crash barriers still break the surface
func _broken_rail(from: Vector2, to: Vector2) -> void:
	var along := (to - from).normalized()
	if from.distance_to(to) > 12.0:
		return
	for side: float in [-9.0, 9.0]:
		var at := (from + to) * 0.5 + Vector2(-along.y, along.x) * side
		box(Vector3(at.x, 0.1, at.y), Vector3(2.6 + rng.next() * 2.2, 0.9 + rng.next() * 0.5, 0.35), "wallB", Role.WALL,
			{"turn_y": -along.angle(), "turn_z": (rng.next() - 0.5) * 0.16})

func _street_lamp(at: Vector2, along: Vector2, warns: bool) -> void:
	push(at.x, -0.4, at.y, -along.angle(), (rng.next() - 0.5) * 0.3, (rng.next() - 0.5) * 0.3)
	pillar(Vector3.ZERO, 0.16, 0.1, 7.0, "steel")
	box(Vector3(0, 7.0, 1.1), Vector3(0.2, 0.14, 2.4), "steel", Role.METAL)
	if warns:
		ball(Vector3(0, 7.4, 0), Vector3.ONE * 0.4, "nred", Role.NEON, {"sides": 8, "random": 0.1})
	pop()

func _walls() -> void:
	for wall: Array in map.data.river_walls:
		_wall(wall, 4.0, 2.4)
	_wall(map.data.seawall, 14.0, 4.5)

func _wall(points: Array, thick: float, top: float) -> void:
	for i in points.size() - 1:
		var a := NightMap.point(points[i])
		var b := NightMap.point(points[i + 1])
		var at := (a + b) * 0.5
		_in_chunk("wall", at, func() -> void:
			box(Vector3(at.x, (top - 6.0) * 0.5, at.y), Vector3(a.distance_to(b) + 0.5, top + 6.0, thick), "slab", Role.WALL,
				{"exact": true, "turn_y": -(b - a).angle()}))

func _shrine() -> void:
	var shape := NightMap.shape_of(map.data.mound)
	var at := middle(shape)
	_in_chunk("shrine", at, func() -> void:
		block(shape, -5.0, 1.6, "wallC")
		push(at.x, 1.6, at.y)
		for step in 4:
			box(Vector3(0, 0.4 + step * 0.8, -2.0 - step), Vector3(16.0 - step * 2.0, 0.8, 14.0 - step * 2.5), "slab")
		for side: float in [-1.0, 1.0]:
			pillar(Vector3(side * 3.4, 0, 8.0), 0.4, 0.34, 7.4, "hull", Role.WOOD)
		box(Vector3(0, 7.5, 8.0), Vector3(9.6, 0.6, 0.7), "hull", Role.WOOD)
		box(Vector3(0, 6.1, 8.0), Vector3(7.6, 0.45, 0.45), "hull", Role.WOOD)
		lamp(Vector3(0, 5.4, 8.0), 0.35)
		pop())

# --- Home ---

func _home() -> void:
	const FLOORS := [8, 7, 9]
	for i in 3:
		var tower: Dictionary = map.data.towers[i]
		var at := NightMap.point(tower.at)
		begin_part("home_%d" % i)
		push(at.x, 0, at.y, -deg_to_rad(tower.turn))
		_tower(FLOORS[i], 300 + i * 17)
		if i == 0:
			push(-NightMap.TOWER_HALF.x - 0.6, FLOORS[i] * STOREY + 1.2, -NightMap.TOWER_HALF.y + 0.6, -PI / 2.0)
			neon_text("HARBOUR", Vector3.ZERO, 3.2, "nred", {"comes_on": 0.1})
			pop()
		pop()
		end_part()
	begin_part("pontoon")
	var deck := NightMap.PONTOON
	var middle_of := deck.get_center()
	box(Vector3(middle_of.x, 0.3, middle_of.y), Vector3(deck.size.x, 0.5, deck.size.y), "wood", Role.WOOD, EXACT)
	for i in 5:
		var z := deck.end.y - 1.0 - i * 8.0
		pillar(Vector3(deck.end.x - 0.2, 0.5, z), 0.08, 0.06, 3.2, "wood2", Role.WOOD)
		lamp(Vector3(deck.end.x - 0.4, 3.5, z), 0.2, "lamp", 2.0)
		if i > 0:
			cable(Vector3(deck.end.x - 0.2, 3.7, z), Vector3(deck.end.x - 0.2, 3.7, z + 8.0), 0.5)
		pot(Vector3(deck.end.x - 0.6, 0.55, z - 3.0), 0.8, i)
	end_part()

func _tower(floors: int, seed_value: int) -> void:
	var half := NightMap.TOWER_HALF
	var top := floors * STOREY + 0.6
	box(Vector3(0, top * 0.5 - 8.0, 0), Vector3(half.x * 2.0, top + 16.0, half.y * 2.0), rng.pick(["wallA", "wallB", "wallC"]), Role.WALL, EXACT)
	for side in 4:
		var width := half.x * 2.0 if side % 2 == 0 else half.y * 2.0
		var out := half.y if side % 2 == 0 else half.x
		push(0, 0, 0, side * PI / 2.0)
		push(-width / 2.0, 0, out)
		facade(width, -1, floors - 1, seed_value + side)
		pop()
		pop()
	push(-half.x, 0, half.y)
	roof(half.x * 2.0, half.y * 2.0, top, seed_value, {"tanks": [[6.0, -7.0, 1.8], [18.0, -15.0, 1.4]], "huts": [[13.0, -10.0, 4.0, 3.0, "sheet2"]],
		"masts": [[21.0, -4.0, 7.0]], "trees": [[4.0, -17.0, 2.2]]})
	pop()

# --- The city ---

func _city() -> void:
	push(0, 0, -240.0)
	_front("city_n", -1000.0, 1400.0, true)
	pop()
	push(-810.0, 0, 0, PI / 2.0)
	_front("city_w", -560.0, 300.0, false)
	pop()
	push(1165.0, 0, 0, -PI / 2.0)
	_front("city_e", -300.0, 560.0, false)
	pop()

# A stretch of city along local x, facing local z
func _front(prefix: String, from: float, to: float, has_trams: bool) -> void:
	const TOP := WardCity.WALL_TOP
	var r := WardRng.new(prefix.hash() % 1000)
	var x := from
	while x < to:
		var end := minf(x + CHUNK, to)
		begin_part("%s_%d" % [prefix, int(x)])
		var centre := (x + end) * 0.5
		box(Vector3(centre, 2.5, -30.0), Vector3(end - x, 13, 60), WardCity.PAINT, Role.WHITE, EXACT)
		for strip_y: float in [TOP + 0.18, 1.2]:
			box(Vector3(centre, strip_y, 0.1), Vector3(end - x, 0.36, 0.4), "cstrip", Role.STRIP, EXACT)
		if has_trams:
			box(Vector3(centre, 31.4, -16.0), Vector3(end - x, 0.9, 3.4), WardCity.PAINT, Role.WHITE, EXACT)
			for i in int((end - x) / 25.0):
				pillar(Vector3(x + i * 25.0, TOP, -16.0), 0.6, 1.3, 22, WardCity.PAINT, Role.WHITE, {"sides": 8, "exact": true})
		_towers(r, x, end)
		end_part()
		x = end

func _towers(r: WardRng, from: float, to: float) -> void:
	for row: Array in [[33.0, -44.0, 45.0, 65.0], [46.0, -112.0, 90.0, 110.0]]:
		var x := from + 14.0
		while x < to:
			WardCity._tower(self, r, x, row[1] - r.next() * 22.0, 19.0 + r.next() * 10.0, row[2] + r.next() * row[3], int(r.next() * 5.0) as WardCity.Tower, 12)
			if row[2] < 50.0 and r.next() < 0.36:
				WardCity._screen(self, Vector3(x + 14.0, 34.0 + r.next() * 26.0, -30.0), 13.0 + r.next() * 6.0, 22.0 + r.next() * 9.0, int(r.next() * 8.0))
			x += row[0] * (0.8 + r.next() * 0.5)
