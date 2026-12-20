class_name RuiShop
extends RefCounted
# Inside Auntie Rui's: the little bait-and-noodle shop behind her stall. A counter with a pot on the go, bait
# jars on the shelves, a fish tank, rods by the door, paper lanterns, a regular on a stool and Rui's cat asleep
# on the counter. Built far away from the ward (at ORIGIN) so the camera inside sees only the room.
#
# Room frame: floor at ORIGIN, x across (-4.5..4.5), z from the counter at the back (-z) to the door (+z).
# The front wall, where the door is, isn't built: the camera looks in from there, like a stage set.

const ORIGIN := Vector3(0, 0, 160)
const HALF := Vector2(4.5, 3.5)
const HEIGHT := 3.2
const DOOR := Vector3(0, 0, 2.9)  # Just inside the door, where you stand when you come in
const RUI_SPOT := Vector3(0.9, 0, -2.55)  # Behind the counter
const REGULAR := Vector3(-2.1, 0, -1.05)  # On a stool at the counter
const COUNTER_Z := -1.9
const CAMERA := Vector3(0.0, 3.0, 6.2)  # Out past the open front of the room, which is left off like a stage set

var root: Node3D
var map: WalkMap

func build(b: WardBuilder) -> void:
	root = Node3D.new()
	root.name = "RuiShop"
	root.position = ORIGIN
	b.root.add_child(root)
	map = WalkMap.new(ORIGIN.y)
	map.add_area(_rect(-4.15, 4.15, -1.35, 3.25))
	_build_shell(b)
	_build_counter(b)
	_build_walls(b)
	_build_lights(b)
	# The regular: a dock worker, hunched over a bowl
	b.kit.person(ORIGIN + REGULAR + Vector3(0, 0.02, 0.1), 0.0, Color(0.08, 0.1, 0.12), false, DistrictKit.Pose.SIT)
	map.add_circle(_xz(REGULAR), 0.45)

static func at(local: Vector3) -> Vector3:
	return ORIGIN + local

func _xz(local: Vector3) -> Vector2:
	return Vector2(ORIGIN.x + local.x, ORIGIN.z + local.z)

func _rect(x0: float, x1: float, z0: float, z1: float) -> Rect2:
	return Rect2(ORIGIN.x + x0, ORIGIN.z + z0, x1 - x0, z1 - z0)

func _build_shell(b: WardBuilder) -> void:
	var floor_mat := WardBuilder.flat_material(Color(0.13, 0.1, 0.085), 0.55)
	var wall_mat := WardBuilder.flat_material(Color(0.07, 0.12, 0.12), 0.85)
	var panel_mat := WardBuilder.flat_material(Color(0.2, 0.11, 0.07), 0.7)
	var ceiling_mat := WardBuilder.flat_material(Color(0.04, 0.04, 0.05), 0.9)
	var w := HALF.x * 2.0
	var d := HALF.y * 2.0
	b.box(root, Vector3(w + 0.4, 0.2, d + 0.4), Vector3(0, -0.1, 0), floor_mat)
	# A dark box round the set and the camera, so nothing of the ward shows past the open front
	var black := WardBuilder.flat_material(Color(0.0, 0.0, 0.0), 1.0)
	var deep := CAMERA.z + 1.5 - HALF.y
	b.box(root, Vector3(w + 0.4, 0.2, deep), Vector3(0, HEIGHT + 0.1, HALF.y + deep / 2), black)
	b.box(root, Vector3(w + 0.4, 0.2, deep), Vector3(0, -0.1, HALF.y + deep / 2), black)
	for side: float in [-1.0, 1.0]:
		b.box(root, Vector3(0.2, HEIGHT, deep), Vector3(side * (HALF.x + 0.1), HEIGHT / 2, HALF.y + deep / 2), black)
	b.box(root, Vector3(w + 0.4, HEIGHT + 0.4, 0.2), Vector3(0, HEIGHT / 2, CAMERA.z + 1.5), black)
	# Floor tiles: a checker of darker squares
	var tile := WardBuilder.flat_material(Color(0.07, 0.06, 0.055), 0.5)
	for ix in 9:
		for iz in 7:
			if (ix + iz) % 2 == 0:
				b.box(root, Vector3(0.98, 0.01, 0.98), Vector3(-4.0 + ix, 0.005, -3.0 + iz), tile)
	b.box(root, Vector3(w + 0.4, 0.2, d + 0.4), Vector3(0, HEIGHT + 0.1, 0), ceiling_mat)
	b.box(root, Vector3(w, HEIGHT, 0.2), Vector3(0, HEIGHT / 2, -HALF.y - 0.1), wall_mat)
	b.box(root, Vector3(0.2, HEIGHT, d), Vector3(-HALF.x - 0.1, HEIGHT / 2, 0), wall_mat)
	b.box(root, Vector3(0.2, HEIGHT, d), Vector3(HALF.x + 0.1, HEIGHT / 2, 0), wall_mat)
	# The way out: a doormat and the cold blue of the street spilling in across the floor
	b.box(root, Vector3(1.4, 0.02, 0.8), Vector3(0, 0.01, HALF.y - 0.45), WardBuilder.flat_material(Color(0.4, 0.06, 0.08), 0.95))
	b.box(root, Vector3(1.3, 0.005, 1.2), Vector3(0, 0.025, HALF.y + 0.3), WardBuilder.glow_material(Color(0.12, 0.3, 0.45), WardBuilder.EMISSION_FILL))
	b.light(root, Color(0.4, 0.6, 0.9), Vector3(0, 1.4, HALF.y + 0.8), 0.6, 3.0)
	# Wood panelling round the lower walls, with a rail on top
	for side: float in [-1.0, 1.0]:
		b.box(root, Vector3(0.04, 1.0, d), Vector3(side * (HALF.x - 0.02), 0.5, 0), panel_mat)
		b.box(root, Vector3(0.08, 0.06, d), Vector3(side * (HALF.x - 0.04), 1.02, 0), panel_mat)
	b.box(root, Vector3(w, 1.0, 0.04), Vector3(0, 0.5, -HALF.y + 0.02), panel_mat)

func _build_counter(b: WardBuilder) -> void:
	var wood := WardBuilder.flat_material(Color(0.32, 0.12, 0.08), 0.6)
	var top := WardBuilder.flat_material(Color(0.55, 0.5, 0.44), 0.35)
	var steel := WardBuilder.flat_material(Color(0.25, 0.25, 0.27), 0.3, 0.8)
	var cz := COUNTER_Z
	b.box(root, Vector3(7.0, 1.0, 0.75), Vector3(-0.3, 0.5, cz), wood)
	b.box(root, Vector3(7.2, 0.07, 0.9), Vector3(-0.3, 1.03, cz), top)
	map.add_block(_rect(-3.95, 3.35, cz - 0.45, cz + 0.45))
	# The pot on the go, bowls and chopsticks, a till
	b.cylinder(root, 0.36, 0.48, Vector3(2.2, 1.3, cz - 0.05), steel, 14)
	b.kit.steam(root, Vector3(2.2, 1.6, cz - 0.05), 0.5)
	for x: float in [-2.1, -0.6, 0.4]:
		b.cylinder(root, 0.17, 0.11, Vector3(x, 1.12, cz + 0.15), WardBuilder.flat_material(Color(0.9, 0.88, 0.82), 0.3), 12)
		b.box(root, Vector3(0.02, 0.02, 0.3), Vector3(x + 0.12, 1.19, cz + 0.12), wood)
	b.box(root, Vector3(0.45, 0.3, 0.35), Vector3(-3.2, 1.22, cz - 0.05), WardBuilder.flat_material(Color(0.12, 0.12, 0.13), 0.4, 0.5))
	b.box(root, Vector3(0.3, 0.08, 0.02), Vector3(-3.2, 1.3, cz + 0.13), WardBuilder.glow_material(Color(0.3, 1.0, 0.5), WardBuilder.EMISSION_ACCENT))
	# Rui's cat, asleep in a curl on the counter, tail round its nose
	var cat := Node3D.new()
	cat.name = "Cat"
	cat.position = Vector3(-1.35, 1.07, cz - 0.05)
	root.add_child(cat)
	var fur := WardBuilder.flat_material(Color(0.12, 0.11, 0.1), 0.9)
	var body := b.sphere(cat, 0.2, Vector3(0, 0.12, 0), fur)
	body.scale = Vector3(1.35, 0.7, 1.0)
	b.sphere(cat, 0.12, Vector3(0.22, 0.1, 0.1), fur)
	for side: float in [-1.0, 1.0]:
		var ear := b.box(cat, Vector3(0.05, 0.08, 0.04), Vector3(0.24 + side * 0.06, 0.21, 0.1), fur)
		ear.rotation.z = side * 0.3
	var tail := b.cylinder(cat, 0.035, 0.42, Vector3(0.02, 0.05, 0.2), fur, 6)
	tail.rotation = Vector3(0, 0, PI / 2)
	# Stools along the counter
	for x: float in [-2.1, -0.6, 0.4, 1.5]:
		b.cylinder(root, 0.04, 0.42, Vector3(x, 0.21, cz + 0.85), steel, 6)
		b.cylinder(root, 0.2, 0.06, Vector3(x, 0.44, cz + 0.85), WardBuilder.flat_material(Color(0.5, 0.08, 0.1), 0.6), 12)
		if x != REGULAR.x:
			map.add_circle(_xz(Vector3(x, 0, cz + 0.85)), 0.22)

func _build_walls(b: WardBuilder) -> void:
	var wood := WardBuilder.flat_material(Color(0.22, 0.13, 0.08), 0.8)
	var z := -HALF.y + 0.25
	# Shelves of bait jars behind the counter, each glowing a little
	for row in 3:
		var y := 1.45 + row * 0.5
		b.box(root, Vector3(5.6, 0.05, 0.35), Vector3(-0.4, y, z), wood)
		for k in 9:
			var col: Color = [Color(0.4, 1.0, 0.5), Color(1.0, 0.6, 0.2), Color(0.3, 0.8, 1.0), Color(1.0, 0.3, 0.5)][(k + row) % 4]
			b.cylinder(root, 0.09, 0.22, Vector3(-3.0 + k * 0.62, y + 0.14, z), WardBuilder.glow_material(col * 0.7, WardBuilder.EMISSION_FILL), 8)
	var sign := b.neon_text(root, "BAIT & NOODLES", WardBuilder.NEON.amber, Vector3(-0.4, 2.95, -HALF.y + 0.05), 0.0, 0.55, Color(0, 0, 0, 0), 1,
		WardBuilder.EMISSION_SIGN)
	sign.cast_light = false  # Its light, a hand from the wall, burnt a hot spot over the middle letters; the room has its own
	# A fish tank on a stand by the left wall, with three little fish in it
	var tank_x := -HALF.x + 0.4
	b.box(root, Vector3(0.6, 0.8, 1.8), Vector3(tank_x, 0.4, 1.0), wood)
	b.box(root, Vector3(0.5, 0.75, 1.7), Vector3(tank_x, 1.18, 1.0), WardBuilder.glow_material(Color(0.05, 0.45, 0.5), WardBuilder.EMISSION_ACCENT))
	for i in 3:
		var fish := b.sphere(root, 0.06, Vector3(tank_x + 0.1, 1.0 + i * 0.18, 0.5 + i * 0.4), WardBuilder.glow_material(Color(1.0, 0.5, 0.15), WardBuilder.EMISSION_ACCENT))
		fish.scale = Vector3(0.6, 0.7, 1.8)
	b.light(root, Color(0.2, 0.8, 0.85), Vector3(tank_x + 0.6, 1.3, 1.0), 0.5, 3.0)
	map.add_block(_rect(-HALF.x, -HALF.x + 0.75, 0.05, 1.95))
	# The bait fridge by the right wall, its door glowing
	var fx := HALF.x - 0.4
	b.box(root, Vector3(0.75, 1.9, 1.1), Vector3(fx, 0.95, 0.3), WardBuilder.flat_material(Color(0.75, 0.78, 0.8), 0.4, 0.3))
	b.box(root, Vector3(0.04, 1.5, 0.9), Vector3(fx - 0.39, 1.05, 0.3), WardBuilder.glow_material(Color(0.4, 0.7, 0.85), WardBuilder.EMISSION_FILL))
	b.light(root, Color(0.6, 0.85, 1.0), Vector3(fx - 0.9, 1.2, 0.3), 0.35, 2.5)
	map.add_block(_rect(HALF.x - 0.8, HALF.x, -0.3, 0.9))
	# Rods leaning by the door, and a tackle rack
	for i in 4:
		var rod := b.cylinder(root, 0.018, 2.4, Vector3(HALF.x - 0.25, 1.2, 2.0 + i * 0.22), WardBuilder.flat_material(Color(0.1, 0.1, 0.1), 0.4, 0.5), 5)
		rod.rotation.z = 0.12
		b.sphere(root, 0.035, Vector3(HALF.x - 0.1, 2.38, 2.0 + i * 0.22), WardBuilder.glow_material([WardBuilder.NEON.cyan, WardBuilder.NEON.pink][i % 2], WardBuilder.EMISSION_SIGN))
	map.add_block(_rect(HALF.x - 0.45, HALF.x, 1.8, 2.9))
	# A photo of Mei on the left wall, a candle under it
	b.box(root, Vector3(0.03, 0.45, 0.35), Vector3(-HALF.x + 0.03, 1.75, -0.8), WardBuilder.flat_material(Color(0.6, 0.55, 0.45), 0.6))
	b.box(root, Vector3(0.02, 0.35, 0.27), Vector3(-HALF.x + 0.05, 1.75, -0.8), WardBuilder.flat_material(Color(0.25, 0.3, 0.32), 0.6))
	b.sphere(root, 0.03, Vector3(-HALF.x + 0.1, 1.42, -0.8), WardBuilder.glow_material(Color(1.0, 0.7, 0.35), WardBuilder.EMISSION_SIGN))
	# Posters: a tide table and a faded koi festival bill
	b.box(root, Vector3(0.02, 0.85, 0.6), Vector3(HALF.x - 0.02, 1.75, -1.3), WardBuilder.flat_material(Color(0.7, 0.66, 0.55), 0.8))
	b.box(root, Vector3(0.02, 0.85, 0.6), Vector3(-HALF.x + 0.02, 1.75, 2.6), WardBuilder.flat_material(Color(0.6, 0.15, 0.18), 0.8))

func _build_lights(b: WardBuilder) -> void:
	# Three red paper lanterns down the room, each a warm light
	for x: float in [-2.6, 0.0, 2.6]:
		b.cylinder(root, 0.008, 0.4, Vector3(x, HEIGHT - 0.2, -0.6), WardBuilder.flat_material(Color(0.05, 0.05, 0.05)), 4)
		var lantern := b.sphere(root, 0.26, Vector3(x, HEIGHT - 0.6, -0.6), WardBuilder.glow_material(Color(0.9, 0.18, 0.15), WardBuilder.EMISSION_FILL))
		lantern.scale = Vector3(1, 1.25, 1)
		b.light(root, Color(1.0, 0.55, 0.35), Vector3(x, HEIGHT - 0.95, -0.4), 0.7, 5.0)
	b.light(root, Color(1.0, 0.7, 0.45), Vector3(0.5, 2.0, -2.6), 0.6, 3.5)  # Over the pot, behind the counter
	b.light(root, Color(1.0, 0.65, 0.4), Vector3(0, 2.4, 1.8), 0.5, 4.5)  # Toward the door, so the fisher reads on the way in
