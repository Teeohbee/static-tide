class_name HarbourTailor
extends RefCounted
# Cuts a skinned figure in the harbour cast's manner: flat facets and printed cloth on the cast's own skeleton. Cloth is
# laid in rings along the bones. Everything's in the angler's measure (feet at the origin, facing +Z, arms out at 45
# degrees, hips 0.92 up) and made taller or broader as it's sewn.

const BONES_FROM := "NeonAngler"
const HIP := Vector3(0.0817, 0.874, 0)
const KNEE := Vector3(0.0931, 0.475, 0.0057)
const ANKLE := Vector3(0.1045, 0.0808, -0.0114)
const SHOULDER := Vector3(0.1425, 1.354, -0.0113)
const ELBOW := Vector3(0.334, 1.1625, -0.0113)
const WRIST := Vector3(0.5052, 0.9912, -0.0113)
const CHIN := Vector3(0, 1.478, -0.004)
const HEAD_SCALE := 0.93
const PRINT_WIDTH := 0.26  # Metres of cloth to a tile

var tall := 1.0
var broad := 1.0
var skeleton: Skeleton3D
var _tools := {}  # Cloth -> SurfaceTool
var _prints := {}

func _init(p_tall: float, p_broad: float) -> void:
	tall = p_tall
	broad = p_broad
	var model: Node = (load(HarbourFigure.MODELS % BONES_FROM) as PackedScene).instantiate()
	var from: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	for bone: int in from.get_bone_count():
		skeleton.add_bone(from.get_bone_name(bone))
		skeleton.set_bone_parent(bone, from.get_bone_parent(bone))
		skeleton.set_bone_rest(bone, Transform3D(Basis.IDENTITY, from.get_bone_rest(bone).origin * tall))
	skeleton.reset_bone_poses()
	model.free()

# The finished figure, ready for poses
func sew(who: String) -> Node3D:
	var mesh := ArrayMesh.new()
	for cloth: String in _tools:
		var tool: SurfaceTool = _tools[cloth]
		tool.generate_normals()
		tool.commit(mesh)
		var material := ShaderMaterial.new()
		material.resource_name = "%s_%s" % [who, cloth]
		material.shader = HarbourProps.CLOTH
		if _prints.has(cloth):
			material.set_shader_parameter(&"fabric", _prints[cloth])
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	var body := MeshInstance3D.new()
	body.name = who + "_Body"
	body.mesh = mesh
	body.skin = skeleton.create_skin_from_rest_transforms()
	skeleton.add_child(body)
	body.skeleton = ^".."
	var model := Node3D.new()
	model.add_child(skeleton)
	return HarbourFigure.rig_up(model)

func print_on(cloth: String, fabric: Texture2D) -> void:
	_prints[cloth] = fabric

# A sleeve of cloth through rings. A ring is {"at": middle, "r": half width and half depth in front, "back": half depth
# behind, "turn": which way its hole faces, "gap": radians left open either side of the front, "w": bone -> weight, or
# a function of the point giving that}.
func tube(cloth: String, rings: Array, sides: int, colour: Color, close_start := false, close_end := false) -> void:
	var down := 0.0
	for k: int in rings.size() - 1:
		var a: Dictionary = rings[k]
		var b: Dictionary = rings[k + 1]
		var next := down + (a.at as Vector3).distance_to(b.at)
		var round_a := TAU * maxf((a.r as Vector2).x, (b.r as Vector2).x)
		for i: int in sides:
			var u := float(i) / sides * round_a
			var v := float(i + 1) / sides * round_a
			_facet(cloth, [_on(a, i, sides), _on(a, i + 1, sides), _on(b, i + 1, sides), _on(b, i, sides)],
				[a, a, b, b], [Vector2(u, down), Vector2(v, down), Vector2(v, next), Vector2(u, next)], b.get("colour", colour))
		down = next
	if close_start:
		_close(cloth, rings[0], sides, colour)
	if close_end:
		_close(cloth, rings[-1], sides, (rings[-1] as Dictionary).get("colour", colour))

func _close(cloth: String, ring: Dictionary, sides: int, colour: Color) -> void:
	for i: int in sides:
		_facet(cloth, [ring.at, _on(ring, i, sides), _on(ring, i + 1, sides)], [ring, ring, ring], [Vector2.ZERO, Vector2(0.05, 0), Vector2(0.05, 0.05)], colour)

static func _on(ring: Dictionary, i: int, sides: int) -> Vector3:
	var gap: float = ring.get("gap", 0.0)
	var a := lerpf(gap, TAU - gap, float(i) / sides) + (ring.get("phase", 0.0) as float)
	var r: Vector2 = ring.r
	var deep: float = r.y if cos(a) > 0.0 else ring.get("back", r.y)
	return (ring.at as Vector3) + (ring.get("turn", Basis.IDENTITY) as Basis) * Vector3(sin(a) * r.x, 0, cos(a) * deep)

# A flat piece, all of it following the same bones
func patch(cloth: String, points: Array, weights: Dictionary, colour: Color) -> void:
	var ring := {"w": weights}
	var uvs := points.map(func(p: Vector3) -> Vector2: return Vector2(p.x + p.z, p.y))
	_facet(cloth, points, points.map(func(_p: Vector3) -> Dictionary: return ring), uvs, colour)

func _facet(cloth: String, points: Array, rings: Array, uvs: Array, colour: Color) -> void:
	if not _tools.has(cloth):
		var made := SurfaceTool.new()
		made.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[cloth] = made
	var tool: SurfaceTool = _tools[cloth]
	for i: int in range(1, points.size() - 1):
		for k: int in [0, i, i + 1]:
			var p: Vector3 = points[k]
			var w: Variant = rings[k].w
			var weights: Dictionary = (w as Callable).call(p) if w is Callable else w
			var bones := PackedInt32Array([0, 0, 0, 0])
			var amounts := PackedFloat32Array([0, 0, 0, 0])
			var n := 0
			for bone: String in weights:
				bones[n] = skeleton.find_bone(bone)
				amounts[n] = weights[bone]
				n += 1
			tool.set_bones(bones)
			tool.set_weights(amounts)
			tool.set_color(colour.srgb_to_linear())
			tool.set_uv((uvs[k] as Vector2) / PRINT_WIDTH)
			tool.add_vertex(p * tall)

# --- What everyone needs ---

func head(shape: String, skin: Color) -> void:
	for plane: Dictionary in FigureKit.head_polygons(shape):
		var points := []
		for p: Vector3 in plane.points:
			points.append(CHIN + p * HEAD_SCALE)
		patch("skin", points, {"Head": 1.0}, skin.darkened(0.25 * (1.0 - float(plane.tone))))
	tube("skin", [{"at": Vector3(0, 1.39, -0.02), "r": Vector2(0.055, 0.05), "w": {"Chest": 1.0}},
		{"at": Vector3(0, 1.45, -0.018), "r": Vector2(0.046, 0.044), "w": {"Neck": 1.0}},
		{"at": Vector3(0, 1.52, -0.012), "r": Vector2(0.046, 0.046), "w": {"Head": 1.0}}], 7, skin.darkened(0.08))

func legs(cloth: String, colour: Color, hem: float) -> void:
	tube(cloth, [{"at": Vector3(0, 1.0, -0.008), "r": Vector2(0.125, 0.092) * broad, "w": {"Hips": 1.0}},
		{"at": Vector3(0, 0.9, -0.008), "r": Vector2(0.15, 0.1) * broad, "back": 0.115 * broad, "w": {"Hips": 1.0}},
		{"at": Vector3(0, 0.82, -0.004), "r": Vector2(0.12, 0.08) * broad, "w": {"Hips": 0.7, "LeftUpperLeg": 0.15, "RightUpperLeg": 0.15}}], 10, colour, false, true)
	for side: Vector3 in [Vector3.ONE, Vector3(-1, 1, 1)]:
		var name := "Left" if side.x > 0.0 else "Right"
		var upper := name + "UpperLeg"
		var lower := name + "LowerLeg"
		var rings := []
		for row: Array in [[HIP + Vector3(0, 0.02, 0), 0.08, {"Hips": 0.5, upper: 0.5}], [HIP.lerp(KNEE, 0.25), 0.079, {upper: 1.0}],
				[HIP.lerp(KNEE, 0.7), 0.062, {upper: 1.0}], [KNEE + Vector3(0, 0.03, 0.002), 0.055, {upper: 0.7, lower: 0.3}],
				[KNEE - Vector3(0, 0.03, -0.002), 0.054, {upper: 0.3, lower: 0.7}], [KNEE.lerp(ANKLE, 0.45), lerpf(0.055, hem, 0.35), {lower: 1.0}],
				[ANKLE - Vector3(0, 0.045, -0.02), hem, {lower: 1.0}]]:
			rings.append({"at": (row[0] as Vector3) * side, "r": Vector2(row[1], (row[1] as float) * 1.06) * broad, "w": row[2]})
		tube(cloth, rings, 8, colour)

func boots(colour: Color, sole: Color) -> void:
	for side: float in [1.0, -1.0]:
		var name := "Left" if side > 0.0 else "Right"
		var foot := {name + "Foot": 1.0}
		var toe := {name + "Toe": 1.0}
		var along := Basis(Vector3.RIGHT, -PI / 2.0)
		var x := ANKLE.x * side
		tube("leather_satin", [{"at": Vector3(x, 0.062, -0.075), "r": Vector2(0.036, 0.036), "turn": along, "w": foot},
			{"at": Vector3(x, 0.07, -0.02), "r": Vector2(0.046, 0.05), "turn": along, "w": foot},
			{"at": Vector3(x + 0.004 * side, 0.058, 0.06), "r": Vector2(0.048, 0.04), "turn": along, "w": foot},
			{"at": Vector3(x + 0.008 * side, 0.046, 0.125), "r": Vector2(0.044, 0.028), "turn": along, "w": toe},
			{"at": Vector3(x + 0.008 * side, 0.036, 0.165), "r": Vector2(0.024, 0.014), "turn": along, "w": toe}], 8, colour, true, true)
		tube("leather_satin", [{"at": Vector3(x + 0.004 * side, 0.03, 0.045), "r": Vector2(0.05, 0.125), "w": foot},
			{"at": Vector3(x + 0.004 * side, 0.0, 0.045), "r": Vector2(0.052, 0.128), "w": foot}], 8, sole, true, true)

func sleeves(cloth: String, colour: Color, cuff: Color, loose := 1.0) -> void:
	for side: Vector3 in [Vector3.ONE, Vector3(-1, 1, 1)]:
		var name := "Left" if side.x > 0.0 else "Right"
		var upper := name + "UpperArm"
		var lower := name + "LowerArm"
		var turn := Basis(Quaternion(Vector3.DOWN, ((WRIST - SHOULDER) * side).normalized()))
		var rings := []
		for row: Array in [[SHOULDER + Vector3(-0.06, 0.012, 0), 0.058, {"Chest": 0.6, upper: 0.4}], [SHOULDER.lerp(ELBOW, 0.08), 0.066, {upper: 1.0}],
				[SHOULDER.lerp(ELBOW, 0.5), 0.056, {upper: 1.0}], [SHOULDER.lerp(ELBOW, 0.9), 0.05, {upper: 0.7, lower: 0.3}],
				[ELBOW.lerp(WRIST, 0.1), 0.05, {upper: 0.3, lower: 0.7}], [ELBOW.lerp(WRIST, 0.6), 0.048, {lower: 1.0}],
				[ELBOW.lerp(WRIST, 0.78), 0.047, {lower: 1.0}], [ELBOW.lerp(WRIST, 0.79), 0.054, {lower: 1.0}, cuff], [ELBOW.lerp(WRIST, 0.98), 0.056, {lower: 1.0}, cuff]]:
			var ring := {"at": (row[0] as Vector3) * side, "r": Vector2.ONE * (row[1] as float) * loose, "turn": turn, "w": row[2]}
			if row.size() > 3:
				ring["colour"] = row[3]
			rings.append(ring)
		tube(cloth, rings, 8, colour)

func hands(skin: Color) -> void:
	for side: String in ["l", "r"]:
		var name: String = HarbourFigure.SIDES[side]
		var out := HarbourFigure._fingers(side)
		var turn := Basis(Quaternion(Vector3.DOWN, out))
		var at := WRIST * Vector3(1.0 if side == "l" else -1.0, 1, 1)
		var hand := {name + "Hand": 1.0}
		tube("skin", [{"at": at - out * 0.03, "r": Vector2(0.024, 0.026), "turn": turn, "w": {name + "LowerArm": 1.0}}, {"at": at + out * 0.005, "r": Vector2(0.021, 0.029), "turn": turn, "w": hand},
			{"at": at + out * 0.045, "r": Vector2(0.018, 0.044), "turn": turn, "w": hand}, {"at": at + out * 0.082, "r": Vector2(0.015, 0.041), "turn": turn, "w": hand}], 7, skin, false, true)
		for finger: Array in [["Fingers", -0.012, 0.025], ["Index", 0.0275, 0.0115]]:
			var root := at + out * 0.08 + Vector3(0, 0, finger[1])
			var joints := [{name + String(finger[0]) + "1": 1.0}, {name + String(finger[0]) + "1": 0.5, name + String(finger[0]) + "2": 0.5}, {name + String(finger[0]) + "2": 1.0}]
			var rings := []
			for k: int in 3:
				rings.append({"at": root + out * (0.04 * k), "r": Vector2(0.0125 - 0.002 * k, (finger[2] as float) * (1.0 - 0.1 * k)), "turn": turn, "w": joints[k]})
			tube("skin", rings, 6, skin, false, true)
		var thumb := skeleton.get_bone_global_rest(skeleton.find_bone(name + "Thumb1")).origin / tall
		var knuckle := skeleton.get_bone_global_rest(skeleton.find_bone(name + "Thumb2")).origin / tall
		var point := (knuckle - thumb).normalized()
		var thumb_turn := Basis(Quaternion(Vector3.DOWN, point))
		tube("skin", [{"at": thumb - point * 0.012, "r": Vector2(0.015, 0.015), "turn": thumb_turn, "w": hand}, {"at": knuckle, "r": Vector2(0.013, 0.013), "turn": thumb_turn, "w": {name + "Thumb1": 1.0}},
			{"at": knuckle + point * 0.032, "r": Vector2(0.009, 0.009), "turn": thumb_turn, "w": {name + "Thumb2": 1.0}}], 5, skin, false, true)

# The top half of a coat or shirt, from the waist to the neck. `open` is how wide its front hangs, neck then waist.
func bodice(cloth: String, colour: Color, ease := 0.0, open := Vector2.ZERO) -> void:
	var rows := [[0.97, 0.128, 0.094, 0.1, {"Hips": 0.8, "Spine": 0.2}], [1.06, 0.122, 0.094, 0.094, {"Spine": 1.0}], [1.17, 0.136, 0.103, 0.108, {"Spine": 0.4, "Chest": 0.6}],
		[1.28, 0.146, 0.108, 0.118, {"Chest": 1.0}], [1.355, 0.142, 0.088, 0.116, {"Chest": 1.0}], [1.405, 0.1, 0.062, 0.092, {"Chest": 1.0}], [1.435, 0.062, 0.046, 0.064, {"Chest": 0.6, "Neck": 0.4}]]
	var rings := []
	for row: Array in rows:
		var up := inverse_lerp(0.97, 1.435, row[0])
		rings.append({"at": Vector3(0, row[0], -0.008), "r": Vector2((row[1] as float) + ease, (row[2] as float) + ease) * broad, "back": ((row[3] as float) + ease) * broad,
			"gap": lerpf(open.y, open.x, up), "w": row[4]})
	tube(cloth, rings, 12, colour)

# The skirts of a coat, swinging with the legs, from the waist to `hem` with `flare` more room at the foot
func skirts(cloth: String, colour: Color, ease: float, hem: float, flare: float, open: float, edge: Color) -> void:
	const ROWS := 5
	var rings := []
	for k: int in ROWS + 1:
		var t := float(k) / ROWS
		var y := lerpf(0.98, hem, t)
		var out := ease + smoothstep(0.0, 0.25, t) * 0.026 + flare * t
		var follow := 0.75 * smoothstep(0.12, 1.0, t)
		var ring := {"at": Vector3(0, y, -0.008), "r": Vector2(0.128 + out, 0.094 + out) * broad, "back": (0.1 + out) * broad, "gap": open + 0.12 * t,
			"w": func(p: Vector3) -> Dictionary:
				var left := smoothstep(-0.07, 0.07, p.x)
				return {"Hips": 1.0 - follow, "LeftUpperLeg": follow * left, "RightUpperLeg": follow * (1.0 - left)}}
		if k == ROWS:
			ring["colour"] = edge
		rings.append(ring)
	rings.insert(ROWS, (rings[ROWS] as Dictionary).merged({"at": Vector3(0, hem + 0.05, -0.008)}, true))
	(rings[ROWS] as Dictionary).erase("colour")
	tube(cloth, rings, 12, colour)

# A collar turned up round the back of the neck, its points out in front
func collar(cloth: String, colour: Color, height: float, open: float) -> void:
	tube(cloth, [{"at": Vector3(0, 1.4, -0.012), "r": Vector2(0.1, 0.078), "back": 0.094, "gap": open, "w": {"Chest": 1.0}},
		{"at": Vector3(0, 1.4 + height * 0.55, -0.016), "r": Vector2(0.086, 0.088), "back": 0.084, "gap": open * 0.9, "w": {"Chest": 0.6, "Neck": 0.4}},
		{"at": Vector3(0, 1.4 + height, -0.018), "r": Vector2(0.106, 0.116), "back": 0.1, "gap": open * 1.05, "w": {"Chest": 0.6, "Neck": 0.4}}], 10, colour)

func belt(colour: Color, buckle: Color, ease: float) -> void:
	var w := {"Hips": 0.8, "Spine": 0.2}
	tube("leather_satin", [{"at": Vector3(0, 1.012, -0.008), "r": Vector2(0.131 + ease, 0.097 + ease) * broad, "back": (0.1 + ease) * broad, "w": w},
		{"at": Vector3(0, 0.972, -0.008), "r": Vector2(0.135 + ease, 0.1 + ease) * broad, "back": (0.104 + ease) * broad, "w": w}], 12, colour)
	var z := (0.1 + ease) * broad - 0.002
	patch("leather_satin", [Vector3(-0.03, 1.018, z), Vector3(0.03, 1.018, z), Vector3(0.03, 0.966, z + 0.004), Vector3(-0.03, 0.966, z + 0.004)], w, buckle)

# Hair from the crown down to `length`, open round the face; it follows the head, and the chest once it's past the neck
func hair(colour: Color, length: float, fringe: float, fullness := 0.0, ends := 1.0) -> void:
	var weigh := func(p: Vector3) -> Dictionary:
		var hang := smoothstep(1.5, 1.36, p.y) * 0.85
		return {"Head": 1.0 - hang, "Chest": hang}
	var rows := [[1.752, 0.03, 0.03, 0.04, 0.0], [1.735, 0.066, 0.066, 0.078, 0.0], [1.69, 0.09, 0.104, 0.108, 0.0], [fringe, 0.096, 0.122, 0.116, 0.0],
		[fringe - 0.004, 0.097, 0.1, 0.117, 0.95], [1.56, 0.098, 0.09, 0.114, 1.05], [1.5, 0.1, 0.09, 0.11, 1.15]]
	for y: float in [1.42, 1.32, 1.22, 1.12]:
		if y > length + 0.03:
			rows.append([y, 0.112, 0.1, 0.136, 1.2])
	rows = rows.filter(func(row: Array) -> bool: return row[0] > length + 0.02)
	rows.append([length, 0.1 * ends, 0.09, 0.128 * ends, 1.35])
	var rings := []
	for i: int in rows.size():
		var row: Array = rows[i]
		var full := fullness * smoothstep(1.76, 1.6, row[0])
		rings.append({"at": Vector3(0, row[0], -0.012), "r": Vector2((row[1] as float) + full, (row[2] as float) + full * 0.4), "back": (row[3] as float) + full,
			"gap": row[4], "w": weigh, "colour": colour.lightened(0.05) if i % 2 else colour})
	tube("hair_matte", rings, 11, colour, true)
