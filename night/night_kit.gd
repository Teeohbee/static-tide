class_name NightKit
extends WardKit
# Builds the flooded ward from NightMap's data: plain blocks, the buoy, the expressway, home far off and the city round it

const CHUNK := 250.0
const SEEN_DOWN_TO := -15.0
const WALLS := ["wallA", "wallB", "wallC", "slab", "sheet2", "tarp3", "hull2"]
const DEAD_LAMP_EVERY := 7
const WARNING_EVERY := 21
const CITY_WEST := -810.0
const CITY_NORTH := -240.0

var map: NightMap

func _init(night_map: NightMap) -> void:
	super(1974)
	map = night_map

func build() -> void:
	for building: Dictionary in map.data.buildings:
		if building.top > SEEN_DOWN_TO:
			_building(building)
	for thing: Dictionary in map.stands:
		_in_chunk("ward", thing.at, _still_stands.bind(thing))
	SunkenCity.draw(self)
	_washing_lines()
	_expressway()
	_walls()
	_home()
	_buoy()
	_lantern()
	_city()
	NightLandmarks.draw(self)

func _in_chunk(prefix: String, p: Vector2, draw: Callable) -> void:
	begin_part("%s_%d_%d" % [prefix, floori(p.x / CHUNK), floori(p.y / CHUNK)])
	draw.call()
	end_part()

# --- Blocks ---

func block(shape: PackedVector2Array, bottom: float, top: float, paint: String, role := Role.WALL, hole := PackedVector2Array()) -> void:
	start(paint, role)
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var along := a.distance_to(b)
		var out := Vector3(b.y - a.y, 0, a.x - b.x).normalized()
		quad(vertex(Vector3(a.x, bottom, a.y), out, 0, 0, along, top - bottom), vertex(Vector3(b.x, bottom, b.y), out, along, 0, along, top - bottom),
			vertex(Vector3(b.x, top, b.y), out, along, top - bottom, along, top - bottom), vertex(Vector3(a.x, top, a.y), out, 0, top - bottom, along, top - bottom))
	for piece: PackedVector2Array in SunkenCity.with_hole(shape, hole):
		var rim := []
		for p in piece:
			rim.append(vertex(Vector3(p.x, top, p.y), Vector3.UP, p.x, p.y))
		var corners := Geometry2D.triangulate_polygon(piece)
		for i in range(0, corners.size(), 3):
			triangle(rim[corners[i]], rim[corners[i + 1]], rim[corners[i + 2]])

func _building(building: Dictionary) -> void:
	var shape := NightMap.shape_of(building.shape)
	var centre := NightMap.middle(shape)
	var top: float = building.top
	_in_chunk("ward", centre, func() -> void:
		block(shape, minf(top - 6.0, SunkenCity.SEABED), top, rng.pick(WALLS), Role.WALL, SunkenCity.fallen_in(shape, top) if top < 0.0 else PackedVector2Array())
		if top > 0.0 and Geometry2D.is_point_in_polygon(centre, shape):
			if building.kind == "wash":
				LeftToRot.roof(self, centre, top, WardRng.new(int(absf(centre.x * 7.0 + centre.y))))
			else:
				_on_the_roof(centre, top)
		if top > 1.8:
			_windows(shape, top, building.kind != "wash"))

func _on_the_roof(at: Vector2, top: float) -> void:
	var q := rng.next()
	push(at.x, top, at.y, rng.next() * TAU)
	if q < 0.4:
		_hut(0.0)
	elif q < 0.7:
		roof_tank(Vector3.ZERO, 1.0, rng)
	if q > 0.55 or q < 0.15:
		push(1.8, 0, 0.8)
		_mast()
		pop()
	pop()

func _still_stands(thing: Dictionary) -> void:
	push(thing.at.x, -NightMap.DRAUGHT, thing.at.y, thing.turn)
	match thing.kind:
		"hut": _hut(NightMap.DRAUGHT)
		"tank": roof_tank(Vector3.ZERO, 1.0, rng)
		"mast": _mast()
		"pole": tube(Vector3(thing.lean * -0.35, 0, 0), Vector3(thing.lean * 0.65, 4.4, 0.2), 0.07, 0.05, "wood2", Role.WOOD)
	pop()

func _hut(sunk: float) -> void:
	box(Vector3(0, 1.3, 0), Vector3(2.6, 2.6 + sunk, 2.2), rng.pick(WALLS))
	box(Vector3(0, 2.7 + sunk * 0.5, 0), Vector3(3.0, 0.16, 2.6), "rust", Role.SHEET)

func _mast() -> void:
	pillar(Vector3.ZERO, 0.07, 0.04, 5.0, "steel")
	for i in 3:
		box(Vector3(0, 3.6 + i * 0.6, 0), Vector3(1.5 - i * 0.35, 0.05, 0.05), "steel", Role.METAL)

func _windows(shape: PackedVector2Array, top: float, may_be_lit: bool) -> void:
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
				_pane(Vector3(0, 0, 0.08), Vector3(1.3, 1.1, 0.12), may_be_lit and rng.next() < 0.01)
				if not may_be_lit and bay % 3 != 1:
					box(Vector3(0, 0.1, 0.18), Vector3(1.8, 0.26, 0.06), "wood", Role.WOOD, {"turn_z": 0.3 - bay % 2 * 0.5, "exact": true})
				pop()

# --- Washline ---

func _washing_lines() -> void:
	var roofs: Array[Vector3] = []
	for building: Dictionary in map.data.buildings:
		if building.kind == "wash" and building.top > 1.0:
			var at := NightMap.middle(NightMap.shape_of(building.shape))
			roofs.append(Vector3(at.x, building.top, at.y))
	for i in roofs.size():
		for j in range(i + 1, roofs.size()):
			var a := roofs[i] + Vector3(0, 2.6, 0)
			var b := roofs[j] + Vector3(0, 2.6, 0)
			if a.distance_to(b) > 34.0 or _crosses_open_water(a, b):
				continue
			_in_chunk("washing", Vector2(a.x, a.z), LeftToRot.washing_line.bind(self, a, b, i * 31 + j))

func _crosses_open_water(a: Vector3, b: Vector3) -> bool:
	for i in 12:
		var at := a.lerp(b, (i + 0.5) / 12.0)
		if map.clearance(Vector2(at.x, at.z)) > BargeHull.RADIUS:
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
	pillar(Vector3(0, -0.85, 0), 0.6, 0.45, 0.15, "steel", Role.METAL, {"sides": 10})
	ball(Vector3(0, -1.9, 0), Vector3(0.85, 1.05, 0.85), "njade", Role.NEON, {"sides": 12, "random": 0.05})
	for rib in 6:
		var out := Vector3(cos(rib * TAU / 6.0), 0, sin(rib * TAU / 6.0))
		for i in 6:
			var from := i * PI / 6.0
			var to := (i + 1) * PI / 6.0
			tube(Vector3(0, -1.9 + cos(from) * 1.12, 0) + out * sin(from) * 0.92, Vector3(0, -1.9 + cos(to) * 1.12, 0) + out * sin(to) * 0.92, 0.04, 0.04, "steel", Role.METAL, {"sides": 4, "exact": true})
	pillar(Vector3(0, -3.12, 0), 0.3, 0.4, 0.16, "steel", Role.METAL, {"sides": 10})
	end_part()

# --- Barriers ---

func _expressway() -> void:
	for ring: Array in map.data.deck_shows:
		var shape := NightMap.shape_of(ring)
		_in_chunk("road", NightMap.middle(shape), _deck.bind(shape))
	for kind: String in ["deck_under", "jam"]:
		for ring: Array in map.data[kind]:
			var shape := NightMap.shape_of(ring)
			_in_chunk("road", NightMap.middle(shape), block.bind(shape, -2.2, NightMap.FREEBOARD, "slab"))
	for ring: Array in map.data.slabs:
		var shape := NightMap.shape_of(ring)
		_in_chunk("road", NightMap.middle(shape), block.bind(shape, -2.0, NightMap.FREEBOARD + rng.next() * 2.1, rng.pick(["slab", "rust", "sheet2", "wallC"])))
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

# Where the road is almost under, some of its crash barriers still stand
func _broken_rail(from: Vector2, to: Vector2) -> void:
	var along := (to - from).normalized()
	if from.distance_to(to) > 12.0:
		return
	for side: float in [-9.0, 9.0]:
		var at := (from + to) * 0.5 + Vector2(-along.y, along.x) * side
		box(Vector3(at.x, NightMap.FREEBOARD + 0.3, at.y), Vector3(2.6 + rng.next() * 2.2, 0.9 + rng.next() * 0.5, 0.35), "wallB", Role.WALL,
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

# --- Home ---

# Far off, with its open side to Washline. Its lamps are far too big, or they'd be too small to see.
func _home() -> void:
	const LAMPS: Array[Vector3] = [Vector3(-9, 5.4, 6), Vector3(-5, 4.6, 6), Vector3(-0.5, 4.2, 6), Vector3(4, 4.6, 6), Vector3(8.5, 5.4, 6), Vector3(-6, 7.0, -3),
		Vector3(-21, 11.0, -6), Vector3(-25, 5.5, -6), Vector3(20, 7.0, -9)]
	begin_part("far_home")
	push(NightMap.HOME.x, 0, NightMap.HOME.y, -PI / 2.0)
	for solid: AABB in [_standing(RooftopPlan.DECK, RooftopPlan.DECK_Y), _standing(RooftopPlan.PENTHOUSE, RooftopPlan.GARDEN_Y)] + RooftopPlan.NEIGHBOURS:
		box(solid.get_center(), solid.size, "wallB", Role.WALL, EXACT)
	for at in LAMPS:
		ball(at, Vector3.ONE * 0.8, "lamp", Role.LAMP, {"sides": 6, "random": 0.05})
	ball(RooftopPlan.RUIS_BAR + Vector3(0, 4.2, 1.6), Vector3.ONE * 0.8, "nred", Role.LAMP, {"sides": 6, "random": 0.05})
	pop()
	end_part()

static func _standing(on: Rect2, top: float) -> AABB:
	return AABB(Vector3(on.position.x, RooftopPlan.SEABED_Y, on.position.y), Vector3(on.size.x, top - RooftopPlan.SEABED_Y, on.size.y))

# Its mast and topmark are far too big for it, or they'd be too small to steer by from Washline
func _buoy() -> void:
	const MAST := NightMap.BUOY_LAMP - 0.4
	begin_part("buoy")
	pillar(Vector3(0, -0.6, 0), 0.6, 0.66, 0.95, "hull", Role.TANK, {"sides": 10, "exact": true})
	for i in 3:
		var foot := Vector3(0.5, 0, 0).rotated(Vector3.UP, i * TAU / 3.0)
		tube(foot + Vector3(0, 0.3, 0), Vector3(0, 3.0, 0), 0.07, 0.05, "hull2")
	pillar(Vector3(0, 0.3, 0), 0.13, 0.1, MAST - 0.3, "hull2")
	pillar(Vector3(0, MAST - 3.2, 0), 0.12, 1.3, 1.5, "hull", Role.TANK, {"sides": 8})
	pillar(Vector3(0, MAST - 1.6, 0), 1.3, 0.12, 1.5, "hull", Role.TANK, {"sides": 8})
	end_part()
	begin_part("buoy_lamp")
	ball(Vector3(0, NightMap.BUOY_LAMP, 0), Vector3.ONE * 0.4, "ngreen", Role.LAMP, {"sides": 8, "random": 0.0})
	end_part()

# --- The city ---

func _city() -> void:
	push(0, 0, CITY_NORTH)
	_front("city_n", -1000.0, 1400.0, true)
	pop()
	push(CITY_WEST, 0, 0, PI / 2.0)
	_front("city_w", -560.0, 300.0, false)
	pop()

# A stretch of city along local x, facing local z
func _front(prefix: String, from: float, to: float, has_trams: bool) -> void:
	const TOP := WardCity.WALL_TOP
	var r := WardRng.new(prefix.hash() % 1000)
	var x := from
	var towers := NightSkyline.towers(r, from, to, not has_trams)
	var adverts := NightSkyline.adverts(r, towers)
	var signs := NightSkyline.signs(r, towers, adverts)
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
		for it in towers:
			if it.x >= x and it.x < end:
				NightSkyline.draw_tower(self, r, it)
		for it in adverts:
			if it.at.x >= x and it.at.x < end:
				NightSkyline.draw_advert(self, it)
		for it in signs:
			if it.at.x >= x and it.at.x < end:
				NightSkyline.draw_sign(self, it)
		end_part()
		x = end
