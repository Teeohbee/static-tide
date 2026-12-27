class_name BargeDressing
extends Node3D
# What your upgrades look like on the barge: the outboard at the stern, the cooler on the roof, the sonar mast,
# the relay antenna, the dive winch on the stern quarter, the aquarium tank with your fish swimming in it, the reel
# on the rod, and the cabin decor (lanterns, planters, the deck chair, the neon koi, the radio, wind chimes and the
# roof hammock).
# The barge calls rebuild() whenever the upgrades or the tank change; everything is made from primitives.
#
# Built in the barge hull's frame: -z is the bow, y is up, the cabin roof is at Barge.ROOF_Y and the side and
# stern decks at DECK_Y. Everything keeps clear of what the tug already carries (WardTug).

const DECK_Y := Barge.DECK_Y
const STERN_Z := Barge.TRANSOM - 0.3

var levels: Dictionary = {}
var tank: Array = []
var _fish: Array[Node3D] = []  # The tank's fish, swimming
var _tank_box := AABB()
var _sonar_light: Node3D
var _exhausts: Array[MeshInstance3D] = []
var _time := 0.0
const REEL_AT := 0.1  # Up the rod from its butt, between the hands
const KNOB := 0.07
const REEL_HANDLE := Vector3(0.125, REEL_AT, -FishingPoses.CRANK_RADIUS)  # The middle of its knob, before it turns

var _handle: Node3D
var _motor: Node3D  # The outboard, turned with the tiller; the twin drives are bolted on
var rod: Node3D  # The rod (the rod tip's parent), for the reel and the rod's finish

func rebuild(p_levels: Dictionary, p_tank: Array) -> void:
	levels = p_levels.duplicate()
	tank = p_tank.duplicate(true)
	for c in get_children():
		c.queue_free()
	_fish.clear()
	_exhausts.clear()
	_sonar_light = null
	var kit := PartKit.new()
	_hang_engine(kit)
	_cooler(kit)
	_sonar(kit)
	_antenna(kit)
	_winch(kit)
	_hold(kit)
	_lamp(kit)
	_tank(kit)
	_decor(kit)
	kit.commit(self)
	_rod_and_reel()

func lv(id: String) -> int:
	return Upgrades.level(levels, id)

func _process(delta: float) -> void:
	_time += delta
	# Fish drift round the tank, turning at the glass
	for i in _fish.size():
		var f := _fish[i]
		var t := _time * (0.35 + 0.07 * (i % 3)) + i * 1.9
		var c := _tank_box.get_center()
		var hx := _tank_box.size.x * 0.36
		var hz := _tank_box.size.z * 0.3
		var p := Vector3(c.x + sin(t) * hx, c.y + sin(t * 1.7 + i) * _tank_box.size.y * 0.18, c.z + sin(t * 0.6 + i * 2.0) * hz)
		var ahead := Vector3(c.x + sin(t + 0.05) * hx, p.y, c.z + sin((t + 0.05) * 0.6 + i * 2.0) * hz)
		f.position = p
		if ahead.distance_to(p) > 0.0001:
			f.rotation.y = atan2(ahead.x - p.x, ahead.z - p.z) - PI * 0.5
	if _sonar_light:
		_sonar_light.visible = fmod(_time, 1.6) < 0.18
	for e in _exhausts:
		e.scale = Vector3.ONE * (0.9 + 0.12 * sin(_time * 9.0))

# --- Engine: a rusty outboard, a rebuilt one with a red cowl, or twin ion drives ---

func _hang_engine(kit: PartKit) -> void:
	_motor = null
	if lv("engine") > 1:
		_engine(kit)
		return
	_motor = Node3D.new()
	_motor.name = "Motor"
	_motor.position = Vector3(0, 0, Barge.TILLER_PIVOT.z)
	add_child(_motor)
	var hung := Node3D.new()
	hung.position = -_motor.position
	_motor.add_child(hung)
	var motor_kit := PartKit.new()
	_engine(motor_kit)
	motor_kit.commit(hung)

func turn_motor(angle: float) -> void:
	if is_instance_valid(_motor):
		_motor.rotation.y = angle

func _engine(kit: PartKit) -> void:
	var M := kit.M
	match lv("engine"):
		0:
			var p := Vector3(0, DECK_Y + 0.35, STERN_Z + 0.6)
			M.add_box(Vector3(0.34, 0.4, 0.42), p, kit.paint, Color(0.38, 0.44, 0.4), 0.05)
			kit.G.add(PartKit.ball(0.03, 5), PartKit.at(p + Vector3(0.12, 0.12, 0.21)), kit.glow, Color(1.0, 0.6, 0.2, 1.5))
			M.add_box(Vector3(0.2, 0.06, 0.4), p + Vector3(0, -0.15, -0.35), kit.metal, Color(0.2, 0.17, 0.14), 0.01)
			M.add(PartKit.cyl(0.05, 0.05, 1.0, 6), PartKit.at(p + Vector3(0, -0.65, 0.05)), kit.metal, Color(0.2, 0.17, 0.14))
		1:
			var p := Vector3(0, DECK_Y + 0.4, STERN_Z + 0.64)
			M.add_box(Vector3(0.42, 0.5, 0.5), p, kit.paint, Color(0.72, 0.1, 0.1), 0.08)
			M.add_box(Vector3(0.44, 0.06, 0.52), p + Vector3(0, -0.24, 0), kit.metal, Color(0.75, 0.75, 0.78), 0.02)
			M.add_box(Vector3(0.2, 0.06, 0.4), p + Vector3(0, -0.2, -0.4), kit.metal, Color(0.3, 0.3, 0.32), 0.01)
			M.add(PartKit.cyl(0.055, 0.055, 1.1, 8), PartKit.at(p + Vector3(0, -0.75, 0.05)), kit.metal, Color(0.55, 0.55, 0.58))
		_:
			for x: float in [-0.55, 0.55]:
				var p := Vector3(x, DECK_Y - 0.2, STERN_Z + 0.45)
				M.add(PartKit.cyl(0.15, 0.18, 0.7, 12), PartKit.at(p, Vector3(PI * 0.5, 0, 0)), kit.metal, Color(0.16, 0.17, 0.2))
				M.add_box(Vector3(0.12, 0.3, 0.4), p + Vector3(0, 0.12, -0.3), kit.metal, Color(0.12, 0.12, 0.14), 0.02)
				kit.G.add(PartKit.cyl(0.15, 0.15, 0.04, 12), PartKit.at(p + Vector3(0, 0, 0.36), Vector3(PI * 0.5, 0, 0)), kit.glow, Color(0.3, 0.95, 1.0, 0.8))
				var flame := MeshInstance3D.new()
				var cone := PartKit.cyl(0.1, 0.0, 0.35, 10)
				flame.mesh = cone
				flame.material_override = PartKit.glow_material(Color(0.25, 0.85, 1.0), PartKit.EMISSION_FILL)
				flame.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				flame.material_override.albedo_color.a = 0.3
				flame.position = p + Vector3(0, 0, 0.55)
				flame.rotation.x = -PI * 0.5
				flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(flame)
				_exhausts.append(flame)
			PartKit.omni(self, Vector3(0, DECK_Y, STERN_Z + 1.0), Color(0.3, 0.9, 1.0), 0.5, 2.5, 0.3)

# --- Cooler, on the low roof behind the wheelhouse ---

func _cooler(kit: PartKit) -> void:
	const R := 1.98
	const X := 0.56
	const Z := 1.45
	match lv("cooler"):
		0:
			kit.M.add_box(Vector3(0.35, 0.32, 0.55), Vector3(X, R + 0.18, Z), kit.paint, Color(0.75, 0.75, 0.72), 0.04)
		1:
			kit.M.add_box(Vector3(0.4, 0.38, 0.7), Vector3(X, R + 0.21, Z), kit.metal, Color(0.55, 0.58, 0.6), 0.03)
			kit.M.add_box(Vector3(0.44, 0.04, 0.74), Vector3(X, R + 0.4, Z), kit.metal, Color(0.35, 0.37, 0.4), 0.01)
		_:
			kit.M.add_box(Vector3(0.45, 0.5, 0.8), Vector3(X, R + 0.27, Z), kit.paint, Color(0.85, 0.88, 0.9), 0.05)
			kit.G.add(ProcMesh.rounded_box(Vector3(0.02, 0.04, 0.6), 0.005), PartKit.at(Vector3(X + 0.23, R + 0.4, Z)), kit.glow, Color(0.3, 0.95, 1.0, 2.0))

# --- Sonar: a mast at the front of the roof with a dish and a blinking red light ---

func _sonar(kit: PartKit) -> void:
	var n := lv("sonar")
	if n == 0:
		return
	var r := Barge.ROOF_Y
	var base := Vector3(-0.62, r, 0.28)
	var h := 0.9 if n == 1 else 1.3
	kit.M.add(PartKit.cyl(0.025, 0.035, h, 6), PartKit.at(base + Vector3(0, h * 0.5, 0)), kit.metal, Color(0.3, 0.3, 0.32))
	var dish := PartKit.ball(0.22 if n == 1 else 0.3, 10)
	kit.M.add(dish, PartKit.at(base + Vector3(0, h - 0.1, -0.08), Vector3(-1.2, 0, 0), Vector3(1, 0.3, 1)), kit.metal, Color(0.75, 0.75, 0.78))
	if n >= 2:
		kit.M.add(PartKit.cyl(0.01, 0.01, 0.5, 4), PartKit.at(base + Vector3(0.12, h + 0.2, 0)), kit.metal, Color(0.2, 0.2, 0.2))
		kit.G.add(PartKit.ball(0.04, 6), PartKit.at(base + Vector3(0.12, h + 0.46, 0)), kit.glow, Color(0.3, 1.0, 0.5, 2.0))
	var blink := MeshInstance3D.new()
	blink.mesh = PartKit.ball(0.045, 6)
	blink.material_override = PartKit.glow_material(Color(1.0, 0.15, 0.15), PartKit.EMISSION_HERO)
	blink.position = base + Vector3(0, h + 0.03, 0)
	add_child(blink)
	_sonar_light = blink

# --- Hold: rails round the foredeck, then racks above them ---

func _hold(kit: PartKit) -> void:
	for rail in lv("hold"):
		var y := 1.42 + rail * 0.24
		for side: float in [-1.0, 1.0]:
			for z: float in [-1.5, -2.5]:
				kit.M.add(PartKit.cyl(0.025, 0.03, 0.24, 6), PartKit.at(Vector3(side * 0.98, y - 0.1, z)), kit.metal, Color(0.3, 0.3, 0.32))
			kit.M.add_box(Vector3(0.05, 0.07, 1.3), Vector3(side * 0.98, y, -2.0), kit.paint, Color(0.78, 0.6, 0.3) if rail == 0 else Color(0.72, 0.1, 0.1), 0.01)

# --- Lamp: a harbour lamp on the wheelhouse roof, then a pink one beside it ---

func _lamp(kit: PartKit) -> void:
	for lamp in lv("lamp"):
		var at := Vector3(0.22 + lamp * 0.36, Barge.ROOF_Y + 0.26, -0.3)
		kit.M.add(PartKit.cyl(0.03, 0.04, 0.26, 6), PartKit.at(at - Vector3(0, 0.13, 0)), kit.metal, Color(0.3, 0.3, 0.32))
		kit.M.add(PartKit.cyl(0.15, 0.1, 0.26, 10), PartKit.at(at + Vector3(0, 0.08, 0), Vector3(-PI * 0.5, 0, 0)), kit.metal, Color(0.72, 0.56, 0.26))
		kit.G.add(PartKit.cyl(0.13, 0.13, 0.03, 10), PartKit.at(at + Vector3(0, 0.08, -0.14), Vector3(PI * 0.5, 0, 0)), kit.glow, Color(1.0, 0.86, 0.6, 1.6) if lamp == 0 else Color(1.0, 0.35, 0.75, 1.6))

# --- Antenna: a lattice mast at the front of the roof, starboard, with a mesh dish and a steady red top light ---

func _antenna(kit: PartKit) -> void:
	if lv("antenna") == 0:
		return
	var base := Vector3(-0.6, Barge.ROOF_Y, 0.74)
	var mast_height := 1.9
	kit.M.add_box(Vector3(0.22, 0.06, 0.22), base + Vector3(0, 0.03, 0), kit.metal, Color(0.14, 0.14, 0.15), 0.01)
	kit.M.add(PartKit.cyl(0.02, 0.04, mast_height, 6), PartKit.at(base + Vector3(0, mast_height * 0.5, 0)), kit.metal, Color(0.35, 0.35, 0.37))
	for rung in 3:
		var rung_height := 0.6 + rung * 0.45
		var rung_width := 0.5 - rung * 0.12
		kit.M.add_box(Vector3(rung_width, 0.025, 0.025), base + Vector3(0, rung_height, 0), kit.metal, Color(0.35, 0.35, 0.37), 0.005)
	var dish := PartKit.ball(0.26, 10)
	kit.M.add(dish, PartKit.at(base + Vector3(0.1, 1.2, 0.05), Vector3(0, 0, -1.1), Vector3(1, 0.25, 1)), kit.metal, Color(0.62, 0.64, 0.66))
	kit.G.add(PartKit.ball(0.04, 6), PartKit.at(base + Vector3(0, mast_height + 0.03, 0)), kit.glow, Color(1.0, 0.2, 0.15, 3.0))

# --- Winch: the dive line's davit on the stern quarter, starboard; a hand crank, a geared drum, then a motor ---

# Where the night rig's cable leaves the winch, hull-local: the davit's sheave, or on a hand crank the drum's
# outboard edge
const WINCH := Vector3(0.98, DECK_Y, STERN_Z - 0.45)

static func winch_head(tier: int) -> Vector3:
	if tier == 0:
		return WINCH + Vector3(0.62, 0.5, 0)
	var post_height := 1.0 if tier == 1 else 1.25
	return WINCH + Vector3(0.75, post_height - 0.06, -0.18)

static func winch_drum(_tier: int) -> Vector3:
	return WINCH + Vector3(0, 0.22, 0)

func _winch(kit: PartKit) -> void:
	var M := kit.M
	var tier := maxi(lv("winch"), lv("haul_winch"))
	var base := WINCH
	var drum_colour: Color = [Color(0.45, 0.32, 0.2), Color(0.3, 0.32, 0.35), Color(0.75, 0.55, 0.15)][tier]
	var drum_radius: float = [0.08, 0.11, 0.13][tier]
	# The frame and the drum of line, lying across the deck
	M.add_box(Vector3(0.36, 0.05, 0.26), base + Vector3(0, 0.03, 0), kit.metal, Color(0.15, 0.14, 0.13), 0.01)
	for side: float in [-0.15, 0.15]:
		M.add_box(Vector3(0.03, 0.26, 0.2), base + Vector3(side, 0.16, 0), kit.metal, Color(0.2, 0.19, 0.18), 0.005)
	M.add(PartKit.cyl(drum_radius, drum_radius, 0.27, 10), PartKit.at(base + Vector3(0, 0.22, 0), Vector3(0, 0, PI * 0.5)), kit.paint, drum_colour)
	if tier == 0:
		# A crank handle on the outboard side
		M.add_box(Vector3(0.02, 0.14, 0.02), base + Vector3(0.18, 0.18, 0), kit.metal, Color(0.5, 0.5, 0.5), 0.003)
		M.add(PartKit.cyl(0.015, 0.015, 0.08, 5), PartKit.at(base + Vector3(0.22, 0.12, 0), Vector3(0, 0, PI * 0.5)), kit.paint, Color(0.6, 0.2, 0.15))
		return
	# A davit: a post and an arm out over the water with a sheave, and the line hanging down from it
	var post_height := 1.0 if tier == 1 else 1.25
	M.add(PartKit.cyl(0.035, 0.045, post_height, 6), PartKit.at(base + Vector3(0.12, post_height * 0.5, -0.18)), kit.metal, Color(0.3, 0.3, 0.32))
	var arm_end := base + Vector3(0.75, post_height, -0.18)
	M.add_box(Vector3(0.65, 0.05, 0.05), base + Vector3(0.44, post_height, -0.18), kit.metal, Color(0.3, 0.3, 0.32), 0.01)
	M.add(PartKit.cyl(0.06, 0.06, 0.03, 8), PartKit.at(arm_end, Vector3(PI * 0.5, 0, 0)), kit.metal, Color(0.55, 0.55, 0.58))
	M.add(PartKit.cyl(0.006, 0.006, post_height + 0.6, 3), PartKit.at(arm_end + Vector3(0, -(post_height + 0.6) * 0.5, 0)), kit.metal, Color(0.1, 0.1, 0.1))
	if tier == 2:
		# The motor housing beside the drum, and an amber running light
		M.add_box(Vector3(0.2, 0.22, 0.22), base + Vector3(-0.28, 0.14, 0), kit.paint, Color(0.75, 0.55, 0.15), 0.03)
		kit.G.add(PartKit.ball(0.03, 6), PartKit.at(base + Vector3(-0.28, 0.28, -0.1)), kit.glow, Color(1.0, 0.65, 0.2, 2.5))

# --- Tank: glass box on the roof with glowing water, plants and your fish ---

func _tank(kit: PartKit) -> void:
	var n := lv("tank")
	var r := Barge.ROOF_Y
	if n > 0:
		var size: Vector3 = [Vector3(0.7, 0.45, 0.4), Vector3(0.95, 0.55, 0.45), Vector3(1.25, 0.65, 0.5)][n - 1]
		var c := Vector3(0.05, r + 0.08 + size.y * 0.5, -0.32)
		_tank_box = AABB(c - size * 0.5, size)
		# Stand, rims and the lid
		kit.M.add_box(Vector3(size.x + 0.08, 0.08, size.z + 0.08), Vector3(c.x, r + 0.04, c.z), kit.metal, Color(0.12, 0.12, 0.13), 0.01)
		kit.M.add_box(Vector3(size.x + 0.04, 0.04, size.z + 0.04), Vector3(c.x, c.y + size.y * 0.5, c.z), kit.metal, Color(0.15, 0.15, 0.16), 0.01)
		# Gravel and weed
		kit.M.add_box(Vector3(size.x - 0.04, 0.06, size.z - 0.04), Vector3(c.x, c.y - size.y * 0.5 + 0.03, c.z), kit.paint, Color(0.3, 0.26, 0.2), 0.01)
		for k in n * 2 + 1:
			var wx := c.x - size.x * 0.4 + size.x * 0.8 * (k + 0.5) / float(n * 2 + 1)
			var wh := size.y * (0.4 + 0.3 * ((k * 7) % 3) / 2.0)
			kit.G.add(PartKit.cyl(0.0, 0.035, wh, 5), PartKit.at(Vector3(wx, c.y - size.y * 0.5 + 0.06 + wh * 0.5, c.z + size.z * (0.2 if k % 2 else -0.2))), kit.glow, Color(0.1, 0.6, 0.3, 0.35))
		# The glowing water, and the glass round it
		var water := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = size - Vector3(0.03, 0.06, 0.03)
		water.mesh = wm
		var w := StandardMaterial3D.new()
		w.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		w.albedo_color = Color(0.1, 0.55, 0.65, 0.32)
		w.emission_enabled = true
		w.emission = Color(0.05, 0.45, 0.55)
		w.emission_energy_multiplier = PartKit.EMISSION_FILL
		w.roughness = 0.05
		w.cull_mode = BaseMaterial3D.CULL_DISABLED
		water.material_override = w
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		water.position = c - Vector3(0, 0.02, 0)
		add_child(water)
		PartKit.omni(self, c + Vector3(0, size.y * 0.6, 0), Color(0.3, 0.85, 0.95), 0.7, 2.2, 0.3)
		if n == 3:
			# The neon canopy over the grand aquarium
			for x: int in [-1, 1]:
				kit.M.add(PartKit.cyl(0.02, 0.02, 0.6, 5), PartKit.at(Vector3(c.x + x * size.x * 0.5, c.y + size.y * 0.5 + 0.3, c.z)), kit.metal, Color(0.1, 0.1, 0.1))
			kit.G.add(ProcMesh.rounded_box(Vector3(size.x + 0.1, 0.05, 0.05), 0.01), PartKit.at(Vector3(c.x, c.y + size.y * 0.5 + 0.6, c.z)), kit.glow, Color(1.0, 0.25, 0.65, 2.5))
		for i in tank.size():
			var fish := FishDb.get_fish(tank[i].id)
			_fish.append(_make_fish(fish, clampf(0.1 + float(tank[i].weight) * 0.025, 0.1, 0.18)))

# A tank-sized model of the fish (FishKit), lifted a little so it reads through the glass at night
func _make_fish(fish: Dictionary, length: float) -> Node3D:
	var f := FishKit.make(fish, length * 1.3)
	for part in f.get_children():
		if part is GeometryInstance3D and part.name.begins_with("Body"):
			(part as GeometryInstance3D).set_instance_shader_parameter("lift", 0.35)
	f.position = _tank_box.get_center()
	add_child(f)
	return f

# --- Cabin decor ---

func _decor(kit: PartKit) -> void:
	var M := kit.M
	var G := kit.G
	var r := Barge.ROOF_Y
	if lv("lanterns") > 0:
		# Red paper lanterns under the eaves on both sides
		for side: float in [-1.0, 1.0]:
			for k in 4:
				var p := Vector3(side * 1.0, r - 0.3, -0.7 + k * 0.5)
				M.add(PartKit.cyl(0.004, 0.004, 0.2, 3), PartKit.at(p + Vector3(0, 0.15, 0)), kit.metal, Color(0.05, 0.05, 0.05))
				G.add(PartKit.ball(0.09, 8), PartKit.at(p, Vector3.ZERO, Vector3(1, 1.25, 1)), kit.glow, Color(1.0, 0.22, 0.15, 1.6))
		PartKit.omni(self, Vector3(1.1, r - 0.3, 0.9), Color(1.0, 0.3, 0.2), 0.6, 2.5, 0.3)
		PartKit.omni(self, Vector3(-1.1, r - 0.3, 0.9), Color(1.0, 0.3, 0.2), 0.6, 2.5, 0.3)
	if lv("planters") > 0:
		# Long planters along both gunwales, shiso and chillies
		for side: float in [-1.0, 1.0]:
			var p := Vector3(side * 1.12, DECK_Y + 0.1, 0.2)
			M.add_box(Vector3(0.22, 0.2, 1.3), p, kit.paint, Color(0.35, 0.2, 0.12), 0.02)
			for k in 6:
				var q := p + Vector3(0, 0.16, -0.55 + k * 0.22)
				M.add(PartKit.ball(0.11, 6), PartKit.at(q, Vector3.ZERO, Vector3(1, 0.7, 1)), kit.paint, Color(0.12, 0.35, 0.12).lerp(Color(0.3, 0.12, 0.25), float(k % 3 == 0)))
				if k % 2 == 1:
					G.add(PartKit.ball(0.025, 4), PartKit.at(q + Vector3(0.04, 0.06, 0)), kit.glow, Color(1.0, 0.15, 0.1, 0.6))
	if lv("deck_chair") > 0:
		# A folding chair and a striped umbrella on the stern deck, port side
		var p := Vector3(-0.8, DECK_Y, STERN_Z - 0.6)
		M.add_box(Vector3(0.45, 0.05, 0.4), p + Vector3(0, 0.3, 0), kit.paint, Color(0.15, 0.5, 0.55), 0.01)
		M.add_box(Vector3(0.45, 0.45, 0.05), p + Vector3(0, 0.5, 0.2), kit.paint, Color(0.15, 0.5, 0.55), 0.01, Vector3(-0.35, 0, 0))
		for x: float in [-0.2, 0.2]:
			M.add(PartKit.cyl(0.015, 0.015, 0.4, 4), PartKit.at(p + Vector3(x, 0.15, 0)), kit.metal, Color(0.7, 0.7, 0.7))
		M.add(PartKit.cyl(0.015, 0.015, 1.5, 4), PartKit.at(p + Vector3(0.3, 0.75, -0.1)), kit.metal, Color(0.7, 0.7, 0.7))
		var canopy := MeshInstance3D.new()
		canopy.mesh = umbrella_canopy()
		canopy.material_override = kit.paint
		canopy.position = p + Vector3(0.3, 1.45, -0.1)
		add_child(canopy)
	if lv("koi_sign") > 0:
		# A hand-bent pink neon koi standing on the roof, facing starboard
		var base := Vector3(0.84, r + 0.75, 0.3)
		M.add_box(Vector3(0.04, 0.5, 0.9), base + Vector3(0, -0.2, 0), kit.metal, Color(0.08, 0.08, 0.09), 0.01)
		var body := PackedVector3Array()
		for k in 15:
			var a := k / 14.0 * TAU
			body.append(base + Vector3(0.03, sin(a) * 0.14, cos(a) * 0.3 - 0.05))
		G.add(ProcMesh.tube(body, 0.018, 5), Transform3D.IDENTITY, kit.glow, Color(1.0, 0.25, 0.6, 3.0))
		var tail := PackedVector3Array([base + Vector3(0.03, 0, 0.25), base + Vector3(0.03, 0.14, 0.42), base + Vector3(0.03, -0.14, 0.42), base + Vector3(0.03, 0, 0.25)])
		G.add(ProcMesh.tube(tail, 0.018, 5), Transform3D.IDENTITY, kit.glow, Color(1.0, 0.25, 0.6, 3.0))
		G.add(PartKit.ball(0.025, 5), PartKit.at(base + Vector3(0.04, 0.04, -0.25)), kit.glow, Color(1.0, 0.9, 0.95, 3.0))
		PartKit.omni(self, base + Vector3(0.4, 0, 0), Color(1.0, 0.3, 0.65), 0.9, 3.0, 0.4)
	if lv("radio") > 0:
		# A valve radio on a record crate by the cabin door, starboard side of the stern deck
		var p := Vector3(1.0, DECK_Y, 2.3)
		M.add_box(Vector3(0.4, 0.3, 0.3), p + Vector3(0, 0.15, 0), kit.paint, Color(0.4, 0.26, 0.14), 0.02)
		for k in 6:
			M.add_box(Vector3(0.02, 0.26, 0.26), p + Vector3(-0.15 + k * 0.06, 0.16, 0), kit.paint, [Color(0.1, 0.1, 0.1), Color(0.6, 0.2, 0.15), Color(0.15, 0.3, 0.5)][k % 3], 0.003)
		M.add_box(Vector3(0.34, 0.22, 0.18), p + Vector3(0, 0.42, 0), kit.paint, Color(0.55, 0.36, 0.2), 0.04)
		G.add(ProcMesh.rounded_box(Vector3(0.18, 0.06, 0.01), 0.005), PartKit.at(p + Vector3(0, 0.45, -0.095)), kit.glow, Color(1.0, 0.7, 0.3, 1.5))
	if lv("wind_chimes") > 0:
		# Old circuit boards on lines, hanging from the front corner of the roof
		var p := Vector3(0.95, r - 0.1, -0.86)
		for k in 5:
			var q := p + Vector3(0, -0.15 - (k % 3) * 0.08, -0.08 * k + 0.16)
			M.add(PartKit.cyl(0.003, 0.003, p.y - q.y, 3), PartKit.at(Vector3(q.x, (p.y + q.y) * 0.5, q.z)), kit.metal, Color(0.6, 0.6, 0.6))
			M.add_box(Vector3(0.01, 0.12, 0.07), q + Vector3(0, -0.06, 0), kit.paint, Color(0.1, 0.4, 0.25), 0.003, Vector3(0, k * 0.7, 0))
			G.add(PartKit.ball(0.008, 4), PartKit.at(q + Vector3(0.008, -0.05, 0)), kit.glow, Color(0.4, 1.0, 0.6, 2.0))
	if lv("hammock") > 0:
		# A rope hammock slung between two posts across the back of the roof
		var a := Vector3(-0.72, r, 0.95)
		var b := Vector3(0.72, r, 0.95)
		for p: Vector3 in [a, b]:
			M.add(PartKit.cyl(0.03, 0.03, 0.8, 6), PartKit.at(p + Vector3(0, 0.4, 0)), kit.paint, Color(0.3, 0.2, 0.12))
		var sling := ProcMesh.catenary(a + Vector3(0, 0.72, 0), b + Vector3(0, 0.72, 0), 0.3, 12)
		for k in 3:
			var off := Vector3(0, 0, -0.12 + k * 0.12)
			var pts := PackedVector3Array()
			for q in sling:
				pts.append(q + off)
			M.add(ProcMesh.tube(pts, 0.025, 4), Transform3D.IDENTITY, kit.paint, Color(0.85, 0.75, 0.55))

static func umbrella_canopy() -> ArrayMesh:
	var radius := 0.6
	var crest_count := 24
	# The original rotated triangular panels form alternating tips and intersections.
	var valley_radius := radius * cos(PI / 3.0) / cos(PI / 3.0 - PI / (crest_count * 2.0))
	var rim := PackedVector3Array()
	for i in crest_count * 2:
		var angle := TAU * i / (crest_count * 2)
		var r := radius if i % 2 == 0 else valley_radius
		rim.append(Vector3(sin(angle) * r, -0.125, cos(angle) * r))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for i in rim.size():
		var stripe := posmod(i + 1, 4) < 2
		surface.set_color(Color(0.85, 0.15, 0.2) if stripe else Color(0.9, 0.85, 0.75))
		var a := rim[i]
		var b := rim[(i + 1) % rim.size()]
		for corner: Vector3 in [Vector3(0, 0.125, 0), b, a, Vector3(0, -0.125, 0), a, b]:
			surface.add_vertex(corner)
	surface.generate_normals()
	return surface.commit()


# --- The rod's finish and the reel on it ---

func _rod_and_reel() -> void:
	if rod == null:
		return
	for c in rod.get_children():
		if c.has_meta("dressing"):
			c.queue_free()
	var rod_col: Color = [Color(0.55, 0.45, 0.25), Color(0.85, 0.95, 0.95), Color(0.08, 0.08, 0.1)][lv("rod")]
	for mi in rod.get_children():
		if mi is MeshInstance3D and not mi.has_meta("dressing") and mi.position.y > 0.5:
			mi.material_override = PartKit.flat_material(rod_col, 0.4, 0.3 if lv("rod") == 2 else 0.0)
	if lv("rod") == 0:
		# Bamboo: darker joints, and electrical tape wound where it's split
		for y: float in [0.75, 1.45, 2.1]:
			_rod_part(PartKit.cyl(0.03, 0.03, 0.025, 8), Vector3(0, y, 0), PartKit.flat_material(Color(0.32, 0.24, 0.12), 0.6, 0.0))
		for y: float in [1.1, 1.75]:
			_rod_part(PartKit.cyl(0.032, 0.032, 0.09, 8), Vector3(0, y, 0), PartKit.flat_material(Color(0.05, 0.05, 0.06), 0.35, 0.0))
	if lv("rod") == 2:
		for k in 4:
			_rod_part(PartKit.cyl(0.032, 0.032, 0.03, 8), Vector3(0, 0.8 + k * 0.45, 0), PartKit.glow_material(Color(1.0, 0.25, 0.6), PartKit.EMISSION_SIGN))
	var reel_col: Color = [Color(0.4, 0.4, 0.42), Color(0.08, 0.08, 0.09), Color(0.8, 0.82, 0.85)][lv("reel")]
	_across_rod(PartKit.cyl(0.055, 0.055, 0.05, 10), 0.052, PartKit.flat_material(reel_col, 0.35, 0.7))
	if lv("reel") == 0:
		# Salvaged: a rusted side plate
		_across_rod(PartKit.cyl(0.042, 0.042, 0.012, 8), 0.08, PartKit.flat_material(Color(0.45, 0.2, 0.08), 0.8, 0.3))
	else:
		var ring_col := Color(1.0, 0.6, 0.2) if lv("reel") == 1 else Color(0.3, 0.95, 1.0)
		_across_rod(PartKit.cyl(0.058, 0.058, 0.012, 10), 0.08, PartKit.glow_material(ring_col, PartKit.EMISSION_SIGN))
	_reel_handle()

func _across_rod(mesh: Mesh, out: float, mat: Material) -> void:
	_rod_part(mesh, Vector3(out, REEL_AT, 0), mat).rotation.z = PI * 0.5

# The crank on the reel's side, turned by turn_reel, with a knob for the right hand
func _reel_handle() -> void:
	_handle = Node3D.new()
	_handle.position = Vector3(REEL_HANDLE.x - KNOB / 2.0, REEL_AT, 0)
	_handle.set_meta("dressing", true)
	rod.add_child(_handle)
	var steel := PartKit.flat_material(Color(0.3, 0.3, 0.32), 0.5, 0.6)
	PartKit.cylinder(_handle, 0.007, FishingPoses.CRANK_RADIUS, Vector3(0, 0, -FishingPoses.CRANK_RADIUS / 2.0), steel).rotation.x = PI * 0.5
	PartKit.cylinder(_handle, 0.013, KNOB, Vector3(KNOB / 2.0, 0, -FishingPoses.CRANK_RADIUS), PartKit.flat_material(Color(0.32, 0.18, 0.09), 0.6, 0.0)).rotation.z = PI * 0.5

func turn_reel(crank: float) -> void:
	if is_instance_valid(_handle):
		_handle.rotation.x = crank

func _rod_part(mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.set_meta("dressing", true)
	rod.add_child(mi)
	return mi
