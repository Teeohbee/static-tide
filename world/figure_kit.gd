class_name FigureKit
extends RefCounted
# People, built as low-poly sculptures: every part is a short loft of 3 to 8 sided rings, flat-shaded, so heads
# have a nose ridge and a hard jaw, coats are chunky octagons and limbs are angular prisms. The figure shader
# (world/shaders/figure.gdshader) lights them in hard bands with a neon rim, so they read as drawn, not as toys.
#
# A figure is described by a spec Dictionary (see DEFAULTS) and built facing -Z with its feet at the origin,
# about 1.8 m tall. emit() pours the parts into ProcMesh mergers, so a crowd costs a handful of meshes;
# make() builds one figure as a tree of rigid segments pivoting at the joints (SEGMENTS), for the named cast and
# the fisher, so FigurePose can move them. The spec's pose is the segments' rest.

enum Pose { STAND, WALK, LEAN, SIT, FISH, WORK, ARMS_CROSSED }

# Builds: overall height, shoulder width, torso depth, limb thickness, coat length added, head size and a hunch
const ARCHETYPES := {
	"slim": {"height": 1.0, "shoulders": 1.0, "depth": 1.0, "limbs": 1.0, "coat": 0.0, "head": 1.0, "hunch": 0.0},
	"squat": {"height": 0.9, "shoulders": 1.18, "depth": 1.45, "limbs": 1.45, "coat": 0.1, "head": 1.05, "hunch": 0.0},
	"tall": {"height": 1.1, "shoulders": 0.96, "depth": 0.95, "limbs": 1.1, "coat": 0.15, "head": 0.95, "hunch": 0.0},
	"broad_coat": {"height": 1.0, "shoulders": 1.35, "depth": 1.3, "limbs": 1.4, "coat": 0.2, "head": 1.0, "hunch": 0.0},
	"hunched_elder": {"height": 0.95, "shoulders": 1.0, "depth": 1.15, "limbs": 1.15, "coat": 0.15, "head": 1.0, "hunch": 0.3},
	"kid": {"height": 0.62, "shoulders": 0.85, "depth": 0.95, "limbs": 1.15, "coat": -0.2, "head": 1.35, "hunch": 0.0},
}
const HEAD_SCALE := 1.2  # Every head, so faces read on a handheld
const TRIANGLE_BUDGET := 800  # One figure, as poured into a crowd's merged mesh
const EYE_SIZE := Vector3(0.042, 0.02, 0.012)
const BROW_SIZE := Vector3(0.058, 0.022, 0.014)
const MOUTH_SIZE := Vector3(0.05, 0.014, 0.024)
const MOUTH_OPEN := 2.8  # How many times its closed height an open mouth is
const MOUTH_COLOR := Color(0.12, 0.04, 0.04)
const FRAME_COLOR := Color(0.07, 0.05, 0.04)
const LENS_COLOR := Color(0.5, 0.6, 0.64)

# Segment -> its parent, parents first
const SEGMENTS := {
	"pelvis": "", "torso": "pelvis", "head": "torso",
	"upper_arm_l": "torso", "forearm_l": "upper_arm_l", "upper_arm_r": "torso", "forearm_r": "upper_arm_r",
	"thigh_l": "pelvis", "shin_l": "thigh_l", "thigh_r": "pelvis", "shin_r": "thigh_r",
}

const DEFAULTS := {
	"pose": Pose.STAND,
	"archetype": "slim",
	"height": 1.0,
	"build": 1.0,                       # Shoulder width
	"skin": Color(0.55, 0.38, 0.28),
	"coat": Color(0.1, 0.1, 0.12),
	"coat_len": 0.5,                    # 0 is a jacket to the waist, 1 reaches the ankles
	"collar": false,                    # Turned up against the rain
	"trousers": Color(0.05, 0.05, 0.06),
	"flares": false,
	"shoes": Color(0.03, 0.03, 0.03),
	"hair": Color(0.06, 0.05, 0.05),
	"hair_style": "crop",               # crop, bun, long, afro, fin, bald
	"hat": "",                          # cap, brim, beanie, hood
	"hat_color": Color(0.06, 0.06, 0.07),
	"eyes": "",                         # shades, visor, glasses
	"eye_color": Color(0.3, 1.0, 0.45),
	"sideburns": false,
	"moustache": false,
	"scarf": Color(0, 0, 0, 0),         # Alpha 0: none
	"apron": Color(0, 0, 0, 0),
	"bag": Color(0, 0, 0, 0),
	"umbrella": 0,                      # 0 none, 1 plain, 2 with a glowing shaft and rim
	"umbrella_color": Color(0.05, 0.05, 0.07),
	"glow_color": Color(0.15, 0.85, 1.0),
	"lift": 0.0,                        # Extra self light (make() only), for the fisher
	"stride": 1.0,                      # WALK: which foot leads and how far, -1 to 1
	"led_trim": Color(0, 0, 0, 0),      # A lit strip down the coat's front and round its hem; alpha 0: none
	"tech_collar": false,               # A hard ring at the neck with a lit seam
	"braids": Color(0, 0, 0, 0),        # Two cable braids down the back of the head, lit at the tips
	"mask": Color(0, 0, 0, 0),          # A rebreather over the mouth
	"pattern": Color(0, 0, 0, 0),       # Bands round a raincoat, in this colour
}

# Muted coats: mostly near-black, with some 70s rust, mustard, olive and teal
const COATS := [
	Color(0.08, 0.08, 0.1), Color(0.15, 0.1, 0.08), Color(0.06, 0.1, 0.12), Color(0.2, 0.05, 0.06),
	Color(0.12, 0.12, 0.1), Color(0.35, 0.16, 0.08), Color(0.4, 0.3, 0.1), Color(0.18, 0.2, 0.1), Color(0.08, 0.22, 0.24),
]
const SKINS := [Color(0.55, 0.38, 0.28), Color(0.4, 0.27, 0.2), Color(0.7, 0.52, 0.4), Color(0.28, 0.18, 0.13), Color(0.62, 0.45, 0.34)]
const STRIDES := [1.0, -1.0, 0.45, -0.7]  # Passers-by caught at different points of a step
const HAIRS := [Color(0.05, 0.04, 0.04), Color(0.05, 0.04, 0.04), Color(0.2, 0.12, 0.07), Color(0.55, 0.55, 0.58), Color(0.35, 0.12, 0.06)]

static var _material: ShaderMaterial
static var _glow: ShaderMaterial

static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://world/shaders/figure.gdshader")
	return _material

static func glow_material() -> ShaderMaterial:
	if _glow == null:
		_glow = ShaderMaterial.new()
		_glow.shader = load("res://world/look/props/glow_vcol.gdshader")
	return _glow

# One figure in its own node, at the origin facing -Z
static func make(spec: Dictionary) -> Node3D:
	return emit_segmented(spec)

# A node tree with one Node3D per segment, named as in SEGMENTS, each at its joint with no rotation at rest. Shins
# and forearms carry a "tip" meta: the ankle or the hand, from their joint.
static func emit_segmented(spec: Dictionary) -> Node3D:
	var node := Node3D.new()
	node.name = "Figure"
	var segs := {}
	for seg in SEGMENTS:
		segs[seg] = {"m": ProcMesh.Merger.new(), "g": ProcMesh.Merger.new(), "pivot": Vector3.ZERO}
	var mouth_xf := emit(null, null, glow_material(), Transform3D.IDENTITY, spec, true, segs)
	var lift: float = spec.get("lift", 0.0)
	var nodes := {"": node}
	for seg: String in SEGMENTS:
		var parent: String = SEGMENTS[seg]
		var n := Node3D.new()
		n.name = seg
		n.position = segs[seg].pivot - (segs[parent].pivot if parent != "" else Vector3.ZERO)
		nodes[parent].add_child(n)
		nodes[seg] = n
		segs[seg].m.commit(n, "Body")
		segs[seg].g.commit(n, "Glow", false)
		if segs[seg].has("tip"):
			n.set_meta("tip", segs[seg].tip - segs[seg].pivot)
	var mouth := Node3D.new()
	mouth.name = "Mouth"
	mouth.transform = Transform3D(mouth_xf.basis.orthonormalized(), mouth_xf.origin - segs.head.pivot)
	nodes.head.add_child(mouth)
	var size := MOUTH_SIZE * mouth_xf.basis.get_scale().x
	var lip := ProcMesh.Merger.new()
	lip.add(block(Vector3(0, -size.y * 0.5, 0), size), Transform3D.IDENTITY, material(), MOUTH_COLOR)
	lip.commit(mouth, "Body")
	nodes.erase("")
	node.set_meta("segments", nodes)
	if lift > 0.0:
		for child in node.find_children("Body*", "GeometryInstance3D", true, false):
			(child as GeometryInstance3D).set_instance_shader_parameter("lift", lift)
	return node

# 0 closed, 1 wide open; the jaw drops from the upper lip
static func open_mouth(figure: Node3D, amount: float) -> void:
	var mouth := figure.find_child("Mouth", true, false) as Node3D
	if mouth:
		mouth.scale.y = 1.0 + clampf(amount, 0.0, 1.0) * (MOUTH_OPEN - 1.0)

# A random passer-by
static func random_spec(rng: RandomNumberGenerator, pose: int, coat: Color, umbrella: bool) -> Dictionary:
	var hat_roll := rng.randf()
	var styles := ["crop", "crop", "bun", "long", "afro", "bald"]
	var spec := {
		"pose": pose,
		"archetype": ARCHETYPES.keys()[rng.randi() % ARCHETYPES.size()],
		"height": rng.randf_range(0.92, 1.06),
		"build": rng.randf_range(0.85, 1.1),
		"skin": SKINS[rng.randi() % SKINS.size()],
		"coat": coat if rng.randf() < 0.45 else COATS[rng.randi() % COATS.size()],
		"coat_len": rng.randf_range(0.0, 0.9),
		"collar": rng.randf() < 0.4,
		"trousers": Color(0.04, 0.04, 0.05) if rng.randf() < 0.7 else Color(0.18, 0.12, 0.08),
		"flares": rng.randf() < 0.3,
		"hair": HAIRS[rng.randi() % HAIRS.size()],
		"hair_style": styles[rng.randi() % styles.size()],
		"hat": "brim" if hat_roll < 0.2 else ("cap" if hat_roll < 0.32 else ("hood" if hat_roll < 0.5 else ("beanie" if hat_roll < 0.6 else ""))),
		"eyes": "shades" if rng.randf() < 0.18 else "",
		"sideburns": rng.randf() < 0.25,
		"moustache": rng.randf() < 0.12,
		"umbrella": (2 if rng.randf() < 0.4 else 1) if umbrella else 0,
		"glow_color": Color(0.15, 0.85, 1.0) if rng.randf() < 0.5 else Color(1.0, 0.18, 0.62),
	}
	var umbrellas := [Color(0.05, 0.05, 0.07), Color(0.05, 0.05, 0.07), Color(0.3, 0.04, 0.08), Color(0.55, 0.55, 0.6)]
	spec["umbrella_color"] = umbrellas[rng.randi() % umbrellas.size()]
	spec["stride"] = STRIDES[int(spec.height * 1000.0) % STRIDES.size()]  # From what's drawn, so the ward's dice don't move
	spec["hat_color"] = spec.coat * 0.8 if rng.randf() < 0.5 else Color(0.06, 0.06, 0.07)
	if rng.randf() < 0.3:
		var scarves := [Color(0.5, 0.08, 0.1), Color(0.08, 0.3, 0.32), Color(0.45, 0.4, 0.3), Color(0.5, 0.35, 0.08)]
		spec["scarf"] = scarves[rng.randi() % scarves.size()]
	if not umbrella and pose != Pose.SIT and rng.randf() < 0.35:
		var bags := [Color(0.3, 0.18, 0.1), Color(0.08, 0.08, 0.08), Color(0.5, 0.45, 0.4)]
		spec["bag"] = bags[rng.randi() % bags.size()]
	_dress(rng, spec)
	return spec

const ACCENT_COATS := [Color(0.75, 0.6, 0.08), Color(0.7, 0.12, 0.22), Color(0.1, 0.5, 0.55), Color(0.55, 0.65, 0.15)]
const PATTERNS := [Color(0.85, 0.8, 0.6), Color(0.9, 0.5, 0.1), Color(0.15, 0.15, 0.17)]
const TRIMS := [Color(0.15, 0.85, 1.0), Color(1.0, 0.18, 0.62), Color(1.0, 0.65, 0.2)]

# The ward's kit, rolled after the rest so the older rolls keep their stream
static func _dress(rng: RandomNumberGenerator, spec: Dictionary) -> void:
	if rng.randf() < 0.1:
		spec["coat"] = ACCENT_COATS[rng.randi() % ACCENT_COATS.size()]
	if rng.randf() < 0.12:
		spec["pattern"] = PATTERNS[rng.randi() % PATTERNS.size()]
	if rng.randf() < 0.15:
		spec["led_trim"] = TRIMS[rng.randi() % TRIMS.size()]
	if not spec.collar and rng.randf() < 0.12:
		spec["tech_collar"] = true
	if spec.hat == "" and spec.hair_style != "bald" and rng.randf() < 0.12:
		spec["braids"] = spec.hair
	if not spec.moustache and rng.randf() < 0.08:
		spec["mask"] = Color(0.16, 0.17, 0.19) if rng.randf() < 0.6 else spec.coat * 0.7

# Pours one figure into the mergers: solid parts into m (figure material), glowing parts into g. Returns where the
# mouth's upper lip sits; with mouth_apart the mouth is left out for the caller to build as its own part. Given
# segs (segment -> {m, g, pivot}), each part goes to its segment's mergers about its pivot, which is filled in.
static func emit(m: ProcMesh.Merger, g: ProcMesh.Merger, glow: Material, xf: Transform3D, p_spec: Dictionary, mouth_apart := false, segs := {}) -> Transform3D:
	var s := DEFAULTS.duplicate()
	s.merge(p_spec, true)
	var mat := material()
	var pose: int = s.pose
	var a: Dictionary = ARCHETYPES.get(s.archetype, ARCHETYPES.slim)
	# A seated build keeps its hips on the seat; only its legs and body grow or shrink about them
	var seat_lift := 0.5 * float(s.height) * (1.0 - float(a.height)) if s.pose == Pose.SIT else 0.0
	var place := xf * Transform3D(Basis().scaled(Vector3.ONE * float(s.height) * float(a.height)), Vector3(0, seat_lift, 0))
	var split := not segs.is_empty()
	var cur := {"seg": "pelvis", "xf": place}
	var add := func(mesh: Mesh, c: Color) -> void:
		if split:
			segs[cur.seg].m.add(mesh, Transform3D(Basis(), -segs[cur.seg].pivot) * cur.xf, mat, c)
		else:
			m.add(mesh, cur.xf, mat, c)
	var add_glow := func(mesh: Mesh, c: Color, energy: float) -> void:
		if split:
			segs[cur.seg].g.add(mesh, Transform3D(Basis(), -segs[cur.seg].pivot) * cur.xf, glow, Color(c.r, c.g, c.b, energy))
		else:
			g.add(mesh, cur.xf, glow, Color(c.r, c.g, c.b, energy))
	var joint := func(seg: String, at: Vector3) -> void:
		if split:
			segs[seg].pivot = place * at

	var hip_y := 0.5 if pose == Pose.SIT else 0.92
	var pivot := Vector3(0, hip_y, 0)
	var tilt := Basis(Vector3.RIGHT, -(0.28 if pose == Pose.LEAN else 0.0) - float(a.hunch))
	var up := func(v: Vector3) -> Vector3: return pivot + tilt * (v - pivot)
	var build: float = s.build * float(a.shoulders)
	var depth: float = a.depth
	var limb: float = a.limbs
	joint.call("pelvis", pivot)
	joint.call("torso", pivot)

	# Legs: hip, knee, ankle for each side
	for side: float in [-1.0, 1.0]:
		var lr := "_r" if side > 0.0 else "_l"
		var hip := Vector3(side * 0.095, hip_y, 0)
		var knee: Vector3
		var ankle: Vector3
		match pose:
			Pose.WALK:
				var lead := side * float(s.stride)
				ankle = Vector3(side * 0.1, 0.08 + maxf(lead, 0.0) * 0.05, lead * 0.24)
				knee = Vector3(side * 0.1, 0.5, lead * 0.06 - 0.06)
			Pose.SIT:
				knee = Vector3(side * 0.11, 0.52, -0.44)
				ankle = Vector3(side * 0.12, 0.08, -0.5)
			Pose.FISH:
				knee = Vector3(side * 0.14, 0.5, -0.03)
				ankle = Vector3(side * 0.17, 0.08, side * 0.06)
			_:
				knee = Vector3(side * 0.1, 0.5, -0.025)
				ankle = Vector3(side * 0.11, 0.08, 0.0)
		var flare := 0.085 if s.flares else 0.048
		var hip_ring := [hip, 0.09 * limb, 0.09 * limb]
		var knee_ring := [knee, 0.062 * limb, 0.064 * limb]
		var ankle_ring := [ankle, flare * limb, flare * limb]
		joint.call("thigh" + lr, hip)
		joint.call("shin" + lr, knee)
		if split:
			segs["shin" + lr]["tip"] = place * ankle
			var knee_joint := knee_ring + [ankle - hip]
			cur.seg = "thigh" + lr
			add.call(loft([hip_ring, knee_joint], 5, PI * 0.5), s.trousers)
			cur.seg = "shin" + lr
			add.call(loft([knee_joint, ankle_ring], 5, PI * 0.5), s.trousers)
		else:
			add.call(loft([hip_ring, knee_ring, ankle_ring], 5, PI * 0.5), s.trousers)
		add.call(block(ankle + Vector3(0, -0.045, -0.05), Vector3(0.1, 0.075, 0.25)), s.shoes)
	cur.seg = "torso"

	# Torso: an octagon from the hips to the shoulders, with a flat front
	var coat: Color = s.coat
	add.call(loft([
		[up.call(Vector3(0, hip_y - 0.03, 0)), 0.17 * sqrt(build), 0.115 * depth],
		[up.call(Vector3(0, hip_y + 0.1, 0)), 0.15 * sqrt(build), 0.105 * depth],
		[up.call(Vector3(0, hip_y + 0.36, -0.01)), 0.2 * build, 0.135 * depth],
		[up.call(Vector3(0, hip_y + 0.5, 0)), 0.26 * build, 0.125 * depth],
		[up.call(Vector3(0, hip_y + 0.56, 0.01)), 0.13, 0.085],
	], 8, PI / 8.0), coat)
	var pattern: Color = s.pattern
	if pattern.a > 0.0:
		var waist := func(y: float) -> Array:  # The torso's ring between hip_y+0.1 and +0.36, a touch proud
			var t := clampf((y - 0.1) / 0.26, 0.0, 1.0)
			return [up.call(Vector3(0, hip_y + y, -0.01 * t)), lerpf(0.15 * sqrt(build), 0.2 * build, t) + 0.006, lerpf(0.105, 0.135, t) * depth + 0.006]
		for band_y in [0.2, 0.3]:
			add.call(loft([waist.call(band_y), waist.call(band_y + 0.04)], 8, PI / 8.0, false, false), pattern)
	var trim: Color = s.led_trim
	if trim.a > 0.0:
		add_glow.call(block(up.call(Vector3(0, hip_y + 0.38, -0.01 - 0.135 * depth * 0.924 - 0.004)), Vector3(0.014, 0.16, 0.01), tilt), trim, 2.2)
	# Coat skirt, flaring to the hem
	var coat_len: float = clampf(float(s.coat_len) + float(a.coat), 0.0, 1.0)
	if pose == Pose.SIT:
		coat_len = minf(coat_len, 0.25)
	cur.seg = "pelvis"
	if coat_len > 0.05:
		var hem_y := lerpf(hip_y - 0.05, 0.3, coat_len)
		var hem_z := -0.12 if pose == Pose.SIT else 0.0
		add.call(loft([
			[up.call(Vector3(0, hip_y + 0.1, 0)), 0.155 * sqrt(build), 0.11 * depth],
			[Vector3(0, hip_y - 0.03, 0.0), 0.19 * sqrt(build), 0.135 * depth],
			[Vector3(0, hem_y, hem_z), (0.2 + 0.11 * coat_len) * sqrt(build), (0.15 + 0.07 * coat_len) * depth],
		], 8, PI / 8.0), coat * 0.92)
		if trim.a > 0.0:
			var hem := [(0.2 + 0.11 * coat_len) * sqrt(build) + 0.006, (0.15 + 0.07 * coat_len) * depth + 0.006]
			add_glow.call(loft([[Vector3(0, hem_y, hem_z), hem[0], hem[1]], [Vector3(0, hem_y + 0.025, hem_z), hem[0], hem[1]]], 8, PI / 8.0, false, false), trim, 1.6)
	if s.apron.a > 0.0:
		add.call(block(Vector3(0, hip_y - 0.16, -0.165 * depth), Vector3(0.3 * build, 0.62, 0.02), Basis(Vector3.RIGHT, 0.12)), s.apron)
		cur.seg = "torso"
		add.call(block(up.call(Vector3(0, hip_y + 0.3, -0.14 * depth)), Vector3(0.2 * build, 0.26, 0.02)), s.apron)
	cur.seg = "torso"
	if s.bag.a > 0.0:
		add.call(block(up.call(Vector3(-0.27 * build, hip_y - 0.04, 0.02)), Vector3(0.08, 0.26, 0.3)), s.bag)
		add.call(loft([[up.call(Vector3(-0.27 * build, hip_y + 0.08, 0.02)), 0.012, 0.012], [up.call(Vector3(0.14, hip_y + 0.53, 0)), 0.012, 0.012]], 3), s.bag * 0.7)

	# Arms: shoulder, elbow, hand, bending outward and back
	var shoulder_y := hip_y + 0.48
	for side: float in [-1.0, 1.0]:
		var sh := Vector3(side * 0.245 * build, shoulder_y, 0.0)
		var hand: Vector3
		match pose:
			Pose.WALK:
				hand = Vector3(side * 0.28, hip_y - 0.03, -side * float(s.stride) * 0.17)
			Pose.LEAN:
				hand = Vector3(side * 0.22, hip_y + 0.1, -0.42)
			Pose.SIT:
				hand = Vector3(side * 0.17, hip_y + 0.07, -0.32)
			Pose.FISH:
				hand = Vector3(0.22, 0.99, -0.3) if side > 0.0 else Vector3(0.14, 1.13, -0.45)
			Pose.WORK:
				hand = Vector3(side * 0.18, hip_y + 0.13, -0.36)
			Pose.ARMS_CROSSED:
				hand = Vector3(-side * 0.1, hip_y + 0.32, -0.19 * depth - 0.03 * (limb - 1.0))
			_:
				hand = Vector3(side * 0.29, hip_y - 0.07, 0.03)
		if pose != Pose.FISH:  # The rod's mount on the barge is fixed to the fishing hands
			hand.x *= float(a.shoulders)
		if int(s.umbrella) > 0 and side > 0.0:
			hand = Vector3(0.12, shoulder_y + 0.04, -0.24)
		var elbow := _elbow(sh, hand, Vector3(side * 0.5, -0.2, 0.7), 0.31)
		if pose == Pose.ARMS_CROSSED:
			elbow = Vector3(side * 0.24 * float(a.shoulders), hip_y + 0.24, -0.08 * depth - 0.03 * (limb - 1.0))
		sh = up.call(sh)
		elbow = up.call(elbow)
		hand = up.call(hand)
		var lr := "_r" if side > 0.0 else "_l"
		joint.call("upper_arm" + lr, sh)
		joint.call("forearm" + lr, elbow)
		var sh_ring := [sh, 0.075 * limb, 0.07 * limb]
		var elbow_ring := [elbow, 0.058 * limb, 0.058 * limb]
		var hand_ring := [hand, 0.045 * limb, 0.045 * limb]
		if split:
			segs["forearm" + lr]["tip"] = place * hand
			var elbow_joint := elbow_ring + [hand - sh]
			cur.seg = "upper_arm" + lr
			add.call(loft([sh_ring, elbow_joint], 5, PI * 0.5), coat * 0.86)
			cur.seg = "forearm" + lr
			add.call(loft([elbow_joint, hand_ring], 5, PI * 0.5), coat * 0.86)
		else:
			add.call(loft([sh_ring, elbow_ring, hand_ring], 5, PI * 0.5), coat * 0.86)
		add.call(block(hand + (hand - elbow).normalized() * 0.04, Vector3(0.06, 0.085, 0.06) * sqrt(limb)), s.skin)
	cur.seg = "head"

	# Neck and head: a hexagonal skull with a ridge down the face, a hard jaw and a nose
	var hb := hip_y + 0.64
	var skin: Color = s.skin
	joint.call("head", up.call(Vector3(0, hip_y + 0.54, 0.0)))
	add.call(loft([[up.call(Vector3(0, hip_y + 0.54, 0.0)), 0.055 * sqrt(limb), 0.055 * sqrt(limb)], [up.call(Vector3(0, hb + 0.06, -0.01)), 0.058 * sqrt(limb), 0.058 * sqrt(limb)]], 5), skin)
	# Everything from here to the hats is the head, grown about the top of the neck
	var hs := HEAD_SCALE * float(a.head)
	var neck_top: Vector3 = up.call(Vector3(0, hb, 0))
	var head_place := place * Transform3D(Basis().scaled(Vector3.ONE * hs), neck_top * (1.0 - hs))
	cur.xf = head_place
	add.call(loft([
		[up.call(Vector3(0, hb, -0.025)), 0.062, 0.068],
		[up.call(Vector3(0, hb + 0.09, -0.01)), 0.09, 0.098],
		[up.call(Vector3(0, hb + 0.17, 0.0)), 0.095, 0.102],
		[up.call(Vector3(0, hb + 0.245, 0.01)), 0.068, 0.078],
	], 6, PI * 0.5), skin)
	add.call(loft([[up.call(Vector3(0, hb + 0.155, -0.098)), 0.017, 0.017], [up.call(Vector3(0, hb + 0.1, -0.124)), 0.004, 0.004]], 3, PI * 0.5), skin)
	# Eyes, or shades, or a glowing visor, as a pair of panels set on the two front faces
	var eye_dark := Color(0.03, 0.025, 0.025)
	match s.eyes:
		"shades":
			for side: float in [-1.0, 1.0]:
				add.call(_face_panel(up, side, hb + 0.145, Vector3(0.075, 0.03, 0.012)), Color(0.02, 0.02, 0.03))
		"visor":
			for side: float in [-1.0, 1.0]:
				add_glow.call(_face_panel(up, side, hb + 0.145, Vector3(0.09, 0.026, 0.014)), s.eye_color, 2.5)
			add.call(loft([[up.call(Vector3(0, hb + 0.13, -0.003)), 0.098, 0.105], [up.call(Vector3(0, hb + 0.16, -0.003)), 0.098, 0.105]], 6, PI * 0.5), Color(0.06, 0.07, 0.08))
		"glasses":
			for side: float in [-1.0, 1.0]:
				add.call(_face_panel(up, side, hb + 0.145, Vector3(0.064, 0.046, 0.008), 0.042), FRAME_COLOR)
				add.call(_face_panel(up, side, hb + 0.145, Vector3(0.05, 0.034, 0.012), 0.042), LENS_COLOR)
				add.call(_face_panel(up, side, hb + 0.143, EYE_SIZE * Vector3(0.8, 0.8, 1.5), 0.04), eye_dark)
				add.call(_face_panel(up, side, hb + 0.183, BROW_SIZE, 0.042), s.hair * 0.9)
			add.call(block(up.call(Vector3(0, hb + 0.152, -0.112)), Vector3(0.03, 0.01, 0.012)), FRAME_COLOR)
		_:
			for side: float in [-1.0, 1.0]:
				add.call(_face_panel(up, side, hb + 0.142, EYE_SIZE, 0.038), eye_dark)
				add.call(_face_panel(up, side, hb + 0.172, BROW_SIZE, 0.04), s.hair * 0.9)
	var mouth_at: Vector3 = up.call(Vector3(0, hb + 0.062, -0.097))
	var mouth_xf := head_place * Transform3D(tilt, mouth_at)
	if not mouth_apart:
		add.call(block(mouth_at + tilt * Vector3(0, -MOUTH_SIZE.y * 0.5, 0), MOUTH_SIZE, tilt), MOUTH_COLOR)
	var mask: Color = s.mask
	if mask.a > 0.0:
		add.call(block(up.call(Vector3(0, hb + 0.065, -0.1)), Vector3(0.12, 0.075, 0.05), tilt), mask)
		for side: float in [-1.0, 1.0]:
			add.call(block(up.call(Vector3(side * 0.062, hb + 0.05, -0.092)), Vector3(0.04, 0.05, 0.05), tilt * Basis(Vector3.UP, side * 0.5)), mask * 0.5)
	elif s.moustache:
		add.call(block(up.call(Vector3(0, hb + 0.07, -0.098)), Vector3(0.07, 0.018, 0.02)), s.hair)
	var braids: Color = s.braids
	if braids.a > 0.0:
		for side: float in [-1.0, 1.0]:
			var root: Vector3 = up.call(Vector3(side * 0.05, hb + 0.17, 0.09))
			var tip: Vector3 = up.call(Vector3(side * 0.075, hb - 0.12, 0.12 + 0.1 * (depth - 1.0)))
			add.call(loft([[root, 0.02, 0.02], [tip, 0.016, 0.016]], 3), braids)
			add_glow.call(block(tip + Vector3(0, -0.015, 0), Vector3(0.02, 0.03, 0.02)), s.glow_color, 2.0)
	if s.sideburns:
		for side: float in [-1.0, 1.0]:
			add.call(block(up.call(Vector3(side * 0.09, hb + 0.11, 0.0)), Vector3(0.018, 0.08, 0.045)), s.hair)

	# Hair, unless a hood or a beanie covers it all
	var hair: Color = s.hair
	var hat: String = s.hat
	if hat != "hood" and hat != "beanie":
		match s.hair_style:
			"afro":
				add.call(loft([
					[up.call(Vector3(0, hb + 0.1, 0.07)), 0.12, 0.12],
					[up.call(Vector3(0, hb + 0.22, 0.06)), 0.16, 0.16],
					[up.call(Vector3(0, hb + 0.34, 0.05)), 0.1, 0.1],
				], 7), hair)
			"bald":
				pass
			_:
				add.call(loft([
					[up.call(Vector3(0, hb + 0.16, 0.012)), 0.103, 0.11],
					[up.call(Vector3(0, hb + 0.235, 0.015)), 0.088, 0.097],
					[up.call(Vector3(0, hb + 0.28, 0.02)), 0.04, 0.05],
				], 6, PI * 0.5), hair)
				add.call(block(up.call(Vector3(0, hb + 0.13, 0.07)), Vector3(0.17, 0.17, 0.06)), hair)
		match s.hair_style:
			"bun":
				add.call(loft([[up.call(Vector3(0, hb + 0.22, 0.1)), 0.05, 0.05], [up.call(Vector3(0, hb + 0.29, 0.13)), 0.06, 0.06], [up.call(Vector3(0, hb + 0.35, 0.15)), 0.03, 0.03]], 6), hair)
			"long":
				add.call(block(up.call(Vector3(0, hb + 0.03, 0.075)), Vector3(0.2, 0.3, 0.07), Basis(Vector3.RIGHT, 0.1)), hair)
			"fin":
				add.call(block(up.call(Vector3(0, hb + 0.27, 0.01)), Vector3(0.05, 0.12, 0.24)), hair)

	# Hats
	var hat_color: Color = s.hat_color
	match hat:
		"cap":
			add.call(loft([[up.call(Vector3(0, hb + 0.19, 0.01)), 0.11, 0.115], [up.call(Vector3(0, hb + 0.27, 0.0)), 0.1, 0.11]], 6, PI * 0.5), hat_color)
			add.call(block(up.call(Vector3(0, hb + 0.2, -0.115)), Vector3(0.15, 0.016, 0.08)), hat_color * 0.85)
		"brim":
			add.call(loft([[up.call(Vector3(0, hb + 0.19, 0.01)), 0.21, 0.21], [up.call(Vector3(0, hb + 0.205, 0.01)), 0.2, 0.2]], 8, PI / 8.0), hat_color)
			add.call(loft([[up.call(Vector3(0, hb + 0.2, 0.01)), 0.098, 0.104], [up.call(Vector3(0, hb + 0.3, 0.01)), 0.08, 0.09]], 6, PI * 0.5), hat_color * 1.2)
		"beanie":
			add.call(loft([[up.call(Vector3(0, hb + 0.15, 0.012)), 0.106, 0.112], [up.call(Vector3(0, hb + 0.25, 0.01)), 0.096, 0.102], [up.call(Vector3(0, hb + 0.31, 0.01)), 0.04, 0.04]], 6, PI * 0.5), hat_color)
		"hood":
			add.call(loft([
				[up.call(Vector3(0, hb - 0.05, 0.06)), 0.125, 0.11],
				[up.call(Vector3(0, hb + 0.14, 0.045)), 0.137, 0.13],
				[up.call(Vector3(0, hb + 0.25, 0.03)), 0.115, 0.12],
				[up.call(Vector3(0, hb + 0.3, 0.025)), 0.05, 0.06],
			], 6, PI * 0.5), hat_color)
			add.call(block(up.call(Vector3(0, hb + 0.212, -0.086)), Vector3(0.17, 0.05, 0.03), tilt * Basis(Vector3.RIGHT, 0.43)), hat_color * 0.3)

	cur.xf = place
	cur.seg = "torso"
	if s.collar:
		add.call(block(up.call(Vector3(0, hb + 0.0, 0.085)), Vector3(0.24, 0.17, 0.03), Basis(Vector3.RIGHT, 0.15)), coat * 0.8)
		for side: float in [-1.0, 1.0]:
			add.call(block(up.call(Vector3(side * 0.13, hb - 0.04, 0.01)), Vector3(0.025, 0.11, 0.12), Basis(Vector3.UP, side * 0.35) * Basis(Vector3.FORWARD, side * 0.25)), coat * 0.8)
	if s.tech_collar:
		add.call(loft([[up.call(Vector3(0, hip_y + 0.55, 0.0)), 0.1, 0.09], [up.call(Vector3(0, hip_y + 0.62, 0.0)), 0.095, 0.085]], 6, PI * 0.5), Color(0.08, 0.09, 0.1))
		add_glow.call(loft([[up.call(Vector3(0, hip_y + 0.6, 0.0)), 0.098, 0.088], [up.call(Vector3(0, hip_y + 0.61, 0.0)), 0.098, 0.088]], 6, PI * 0.5, false, false), s.glow_color, 1.8)
	var scarf: Color = s.scarf
	if scarf.a > 0.0:
		add.call(loft([[up.call(Vector3(0, hip_y + 0.53, 0.0)), 0.13, 0.105], [up.call(Vector3(0, hip_y + 0.6, -0.005)), 0.08, 0.075]], 6, PI * 0.5, true, false), scarf)

	# Umbrella, held in the right hand
	var umbrella: int = s.umbrella
	cur.seg = "forearm_r"
	if umbrella > 0:
		var grip: Vector3 = up.call(Vector3(0.12, shoulder_y + 0.04, -0.24))
		var top := grip + Vector3(0, 0.78, 0)
		add.call(loft([[top + Vector3(0, 0.04, 0), 0.02, 0.02], [top, 0.08, 0.08], [top + Vector3(0, -0.22, 0), 0.62, 0.62]], 8, PI / 8.0), s.umbrella_color)
		var gc: Color = s.glow_color
		if umbrella == 2:
			add_glow.call(loft([[grip, 0.016, 0.016], [top, 0.016, 0.016]], 4), gc, 1.4)
			add_glow.call(loft([[top + Vector3(0, -0.215, 0), 0.625, 0.625], [top + Vector3(0, -0.235, 0), 0.625, 0.625]], 8, PI / 8.0, false, false), gc, 0.6)
		else:
			add.call(loft([[grip, 0.012, 0.012], [top, 0.012, 0.012]], 4), Color(0.1, 0.1, 0.1))
	return mouth_xf

# Where the elbow goes for a two-bone arm of bone length l, bending toward hint
static func _elbow(sh: Vector3, hand: Vector3, hint: Vector3, l: float) -> Vector3:
	var mid := (sh + hand) * 0.5
	var d := sh.distance_to(hand)
	if d >= 2.0 * l:
		return mid
	var axis := (hand - sh).normalized()
	var bend := (hint - axis * hint.dot(axis)).normalized()
	return mid + bend * sqrt(l * l - d * d * 0.25)

# A small panel lying on one of the two front faces of the hexagonal head (eyes, brows, shades)
static func _face_panel(up: Callable, side: float, y: float, size: Vector3, x := 0.04) -> Mesh:
	var z := -0.104 + 0.049 * x / 0.08 - size.z * 0.35
	var center: Vector3 = up.call(Vector3(side * x, y, z))
	return block(center, size, Basis(Vector3.UP, -side * 0.55))

# A box of size at center, turned by basis, as a 4-sided loft
static func block(center: Vector3, size: Vector3, basis := Basis.IDENTITY) -> Mesh:
	var half := basis * Vector3(0, size.y * 0.5, 0)
	var fwd := basis * Vector3(0, 0, -1)
	return loft([[center - half, size.x * 0.7071, size.z * 0.7071], [center + half, size.x * 0.7071, size.z * 0.7071]], 4, PI * 0.25, true, true, fwd)

# A flat-shaded loft through rings [center, rx, rz]. Each ring lies across the path; rx runs along the body's
# right (fwd x path) and rz along fwd. phase turns the polygon: PI/2 puts a corner at the front. A ring's optional
# fourth entry sets the direction it faces, so a limb split at a joint keeps the joint ring it had whole.
static func loft(rings: Array, sides: int, phase := 0.0, cap_start := true, cap_end := true, fwd := Vector3(0, 0, -1)) -> ArrayMesh:
	var pts: Array[PackedVector3Array] = []
	var centers: Array[Vector3] = []
	var n := rings.size()
	for i in n:
		var c: Vector3 = rings[i][0]
		var prev: Vector3 = rings[maxi(i - 1, 0)][0]
		var next: Vector3 = rings[mini(i + 1, n - 1)][0]
		var axis: Vector3 = (rings[i][3] if rings[i].size() > 3 else next - prev).normalized()
		var f := fwd
		if absf(axis.dot(f)) > 0.95:
			f = Vector3.UP if absf(axis.y) < 0.95 else Vector3(0, 0, -1)
		var right := f.cross(axis).normalized()
		var front := axis.cross(right).normalized()
		var ring := PackedVector3Array()
		for k in sides:
			var a := phase + TAU * k / sides
			ring.append(c + right * cos(a) * float(rings[i][1]) + front * sin(a) * float(rings[i][2]))
		pts.append(ring)
		centers.append(c)
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	for i in n - 1:
		var mid := (centers[i] + centers[i + 1]) * 0.5
		for k in sides:
			var k2 := (k + 1) % sides
			var a := pts[i][k]
			var b := pts[i][k2]
			var c := pts[i + 1][k2]
			var d := pts[i + 1][k]
			_tri(v, nm, a, b, c, (a + b + c) / 3.0 - mid)
			_tri(v, nm, a, c, d, (a + c + d) / 3.0 - mid)
	if cap_start:
		var out := centers[0] - centers[1]
		for k in sides:
			_tri(v, nm, centers[0], pts[0][k], pts[0][(k + 1) % sides], out)
	if cap_end:
		var out := centers[n - 1] - centers[n - 2]
		for k in sides:
			_tri(v, nm, centers[n - 1], pts[n - 1][k], pts[n - 1][(k + 1) % sides], out)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nm
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh

# Godot's front faces wind clockwise: order the triangle so it faces along out, with a flat normal
static func _tri(v: PackedVector3Array, nm: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var cr := (b - a).cross(c - a)
	if cr.length_squared() < 1e-14:
		return
	var normal := cr.normalized()
	if cr.dot(out) > 0.0:
		v.append_array(PackedVector3Array([a, c, b]))
	else:
		v.append_array(PackedVector3Array([a, b, c]))
		normal = -normal
	nm.append_array(PackedVector3Array([normal, normal, normal]))
