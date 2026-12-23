class_name HarbourFigure
extends SkeletonModifier3D
# A harbour cast model standing in for a FigureKit figure: same facing, same "segments" for FigurePose and FigureIdle
# to turn. The model's own idle clip plays underneath, and each segment's turn is laid over it, unless it's told to be
# still: then the limbs go exactly where the segments put them, for planted feet and hands on a rod.

const MODELS := "res://assets/harbour_cast/characters/%s.glb"
const BONES := {
	"pelvis": "Hips", "torso": "Spine", "head": "Head",
	"upper_arm_l": "LeftUpperArm", "forearm_l": "LeftLowerArm", "upper_arm_r": "RightUpperArm", "forearm_r": "RightLowerArm",
	"thigh_l": "LeftUpperLeg", "shin_l": "LeftLowerLeg", "thigh_r": "RightUpperLeg", "shin_r": "RightLowerLeg",
}
const TIPS := {"forearm_l": "LeftHand", "forearm_r": "RightHand", "shin_l": "LeftFoot", "shin_r": "RightFoot"}
const SMALL_THINGS_SEEN := 40.0  # Metres; past it, what people hold and wear is a pixel or two
const GESTURE_TAKES_OVER := 0.6
const TURNED := Quaternion(0, 1, 0, 0)  # The models face +Z and figures face -Z

const SIDES := {"l": "Left", "r": "Right"}
const OPEN := {"Index1": 0.25, "Index2": 0.3, "Fingers1": 0.3, "Fingers2": 0.35}  # How far each joint curls at rest...
const CLOSED := {"Index1": 1.15, "Index2": 1.5, "Fingers1": 1.25, "Fingers2": 1.6, "Thumb1": 0.5, "Thumb2": 0.8}  # ...and round a bar
const PALM := Vector2(0.07, 0.022)  # From the wrist to what the hand holds: along the hand, and out of the palm

var stance := {}  # Segment -> how they hold themselves over the clip, as FigurePose turns
var still := 0.0  # 0 the clip plays under the segments; 1 the segments alone say where the bones are
var breath := 0.0  # How deep someone with no clip of their own breathes; 1 is easy
var hushed := {}  # Bones the clip never moves
var _grips := {}  # Side -> the hand's turn in the figure's space, closed round a bar
var _time := randf() * 20.0
var _hips := -1
var _pelvis_rest := Vector3.ZERO
var _still_pose: Array[Quaternion] = []  # Every bone's own turn with the limbs hanging straight
var _segments := {}
var _order: Array[int] = []  # Driven bones, parents first
var _segment_of := {}  # Bone -> segment

static func make(model: String) -> Node3D:
	return rig_up((load(MODELS % model) as PackedScene).instantiate())

static func rig_up(body: Node3D) -> Node3D:
	var figure := Node3D.new()
	figure.name = "Figure"
	body.name = "Model"
	body.quaternion = TURNED
	figure.add_child(body)
	var skeleton: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	var rig := HarbourFigure.new()
	rig.name = "Rig"
	skeleton.add_child(rig)
	rig._add_segments(figure, skeleton)
	return figure

static func skeleton_of(figure: Node3D) -> Skeleton3D:
	return figure.find_children("*", "Skeleton3D", true, false)[0]

# Hangs a mesh on a bone; `at` is where it goes on the model at rest, in the model's own space
static func hold(figure: Node3D, bone: String, mesh: Mesh, material: Material, at: Transform3D) -> MeshInstance3D:
	var skeleton := skeleton_of(figure)
	var attachment := BoneAttachment3D.new()
	attachment.name = "%sHolds%s" % [bone, mesh.resource_name]
	skeleton.add_child(attachment)
	attachment.bone_name = bone
	var piece := MeshInstance3D.new()
	piece.name = mesh.resource_name
	piece.mesh = mesh
	piece.material_override = material
	piece.visibility_range_end = SMALL_THINGS_SEEN
	piece.transform = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse() * at
	attachment.add_child(piece)
	return piece

# Fixes something flat to the front of whatever they wear, at a height and distance from the middle
static func pin_on(figure: Node3D, bone: String, mesh: Mesh, material: Material, at: Vector2) -> MeshInstance3D:
	var from := Vector3(at.x, at.y, 1.0)
	var nearest := Vector3(at.x, at.y, -INF)
	var out := Vector3.BACK
	for piece: MeshInstance3D in skeleton_of(figure).find_children("*", "MeshInstance3D", true, false):
		if piece.skin == null:
			continue
		var faces := piece.mesh.get_faces()
		for i: int in range(0, faces.size(), 3):
			var hit: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.FORWARD, faces[i], faces[i + 1], faces[i + 2])
			if hit != null and (hit as Vector3).z > nearest.z:
				nearest = hit
				out = (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i]).normalized()
	if is_inf(nearest.z):
		return null
	out *= signf(out.z)
	return hold(figure, bone, mesh, material, Transform3D(Basis.looking_at(-out, Vector3.UP), nearest + out * 0.004))

# Dyes one of the model's cloths. Cream and black in its print stay as they are unless it's dyed `through`.
static func dye(figure: Node3D, cloth: String, colour: Color, through := false) -> void:
	for piece: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		for i: int in piece.mesh.get_surface_count():
			var plain := piece.mesh.surface_get_material(i) as ShaderMaterial
			if plain != null and plain.resource_name.contains("_%s_" % cloth):
				var dyed: ShaderMaterial = plain.duplicate()
				dyed.set_shader_parameter(&"dye", Vector4(colour.r, colour.g, colour.b, 2.0 if through else 1.0))  # A Color would be made linear
				piece.set_surface_override_material(i, dyed)

# Paints the body afresh facet by facet: `pick` is given the bone a facet follows most, its colour and its middle at
# rest (the model's space, display colours) and returns its new colour
static func repaint(figure: Node3D, pick: Callable) -> void:
	var body: MeshInstance3D = figure.find_children("*_Body", "MeshInstance3D", true, false)[0]
	var skeleton := skeleton_of(figure)
	var painted := ArrayMesh.new()
	for i: int in body.mesh.get_surface_count():
		var tool := MeshDataTool.new()
		tool.create_from_surface(body.mesh as ArrayMesh, i)
		for face: int in tool.get_face_count():
			var corners: Array[int] = [tool.get_face_vertex(face, 0), tool.get_face_vertex(face, 1), tool.get_face_vertex(face, 2)]
			var middle := (tool.get_vertex(corners[0]) + tool.get_vertex(corners[1]) + tool.get_vertex(corners[2])) / 3.0
			var colour := tool.get_vertex_color(corners[0])
			var chosen: Color = pick.call(_main_bone(tool, corners[0], body.skin, skeleton), colour.linear_to_srgb(), middle)
			for corner: int in corners:
				tool.set_vertex_color(corner, chosen.srgb_to_linear())
		tool.commit_to_surface(painted)
		painted.surface_set_material(i, body.mesh.surface_get_material(i))
	body.mesh = painted

static func _main_bone(tool: MeshDataTool, vertex: int, skin: Skin, skeleton: Skeleton3D) -> String:
	var weights := tool.get_vertex_weights(vertex)
	var best := 0
	for i: int in weights.size():
		if weights[i] > weights[best]:
			best = i
	var bind := tool.get_vertex_bones(vertex)[best]
	var named := skin.get_bind_name(bind)
	return String(named) if named != &"" else skeleton.get_bone_name(skin.get_bind_bone(bind))

# Pours a body's plain surfaces into one, since the ward draws leather, metal and skin alike; prints, lamps and glass
# stay apart. Do it last: cloths can't be told apart by name afterwards.
static func gather(figure: Node3D) -> Node3D:
	for piece: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		var plain: Array[int] = []
		for i: int in piece.mesh.get_surface_count():
			if _is_plain(piece.get_active_material(i)):
				plain.append(i)
		if plain.size() < 2:
			continue
		var gathered := ArrayMesh.new()
		var tool := SurfaceTool.new()
		for i: int in plain:
			tool.append_from(piece.mesh, i, Transform3D.IDENTITY)
		tool.commit(gathered)
		gathered.surface_set_material(0, piece.get_active_material(plain[0]))
		for i: int in piece.mesh.get_surface_count():
			if not i in plain:
				gathered.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, piece.mesh.surface_get_arrays(i))
				gathered.surface_set_material(gathered.get_surface_count() - 1, piece.get_active_material(i))
		for i: int in piece.get_surface_override_material_count():
			piece.set_surface_override_material(i, null)
		piece.mesh = gathered
	return figure

static func _is_plain(material: Material) -> bool:
	var cloth := material as ShaderMaterial
	return cloth != null and ["fabric", "glow", "dye"].all(func(setting: String) -> bool: return cloth.get_shader_parameter(setting) == null)

# For someone who only ever plays their clip: the rig stands aside, and they start partway in so no two move together
static func leave_to_clip(figure: Node3D, starting: float) -> void:
	rig_of(figure).active = false
	var player: AnimationPlayer = figure.find_children("*", "AnimationPlayer", true, false)[0]
	player.ready.connect(func() -> void:
		player.play("Idle")
		player.seek(starting, true), CONNECT_ONE_SHOT)

static func rig_of(figure: Node3D) -> HarbourFigure:
	return skeleton_of(figure).get_node("Rig")

# Keeps the clip off one arm, which then hangs where the segments and stance put it
func hush_arm(side: String) -> void:
	var skeleton: Skeleton3D = get_parent()
	for bone: int in skeleton.get_bone_count():
		var bone_name := skeleton.get_bone_name(bone)
		if bone_name.begins_with(SIDES[side]) and not (bone_name.contains("Leg") or bone_name.contains("Foot") or bone_name.contains("Toe")):
			hushed[bone] = true

# Where a hand holds things, in its bone's own space
static func palm(side: String) -> Vector3:
	return _fingers(side) * PALM.x + _out_of_palm(side) * PALM.y

static func _fingers(side: String) -> Vector3:
	return Vector3(1 if side == "l" else -1, -1, 0).normalized()

static func _out_of_palm(side: String) -> Vector3:
	return Vector3(-1 if side == "l" else 1, -1, 0).normalized()

# Closes a hand round a bar at `point` running along `axis`, thumb toward its far end, both in the figure's space
static func grip(figure: Node3D, side: String, point: Vector3, axis: Vector3, elbow_hint: Vector3) -> void:
	var rig := rig_of(figure)
	var forearm: Node3D = rig._segments["forearm_" + side]
	var wrist := point
	for i: int in 3:
		FigurePose.reach(figure, side, wrist, elbow_hint)
		var along := FigurePose.in_figure(figure, forearm).basis * Vector3.DOWN
		rig._grips[side] = _round_bar(side, along, axis.normalized())
		wrist = point - (rig._grips[side] as Quaternion) * palm(side)
	FigurePose.reach(figure, side, wrist, elbow_hint)

# Opens a hand again
static func let_go(figure: Node3D, side: String) -> void:
	rig_of(figure)._grips.erase(side)

# Puts something in a hand that's closed round it: the mesh stands along +y, its middle in the palm
static func put_in_hand(figure: Node3D, side: String, mesh: Mesh, material: Material, how := Transform3D.IDENTITY) -> MeshInstance3D:
	var skeleton := skeleton_of(figure)
	var bone: String = SIDES[side] + "Hand"
	var upright := Basis(Vector3.RIGHT, PI / 2.0)  # The bar runs along the closed hand's +z
	return hold(figure, bone, mesh, material, Transform3D(upright, skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin + palm(side)) * how)

# Where the hand's hold is now, by the segments
static func held_at(figure: Node3D, side: String) -> Vector3:
	var rig := rig_of(figure)
	var forearm: Node3D = rig._segments["forearm_" + side]
	return FigurePose.in_figure(figure, forearm) * (forearm.get_meta("tip") as Vector3) + (rig._grips[side] as Quaternion) * palm(side)

static func _round_bar(side: String, along: Vector3, axis: Vector3) -> Quaternion:
	var fingers := (along - axis * along.dot(axis)).normalized()
	var was := Basis(_fingers(side), Vector3.BACK, _fingers(side).cross(Vector3.BACK))
	return (Basis(fingers, axis, fingers.cross(axis)) * was.transposed()).get_rotation_quaternion()

func _add_segments(figure: Node3D, skeleton: Skeleton3D) -> void:
	for seg: String in FigureKit.SEGMENTS:
		var parent_name: String = FigureKit.SEGMENTS[seg]
		var node := Node3D.new()
		node.name = seg
		var parent: Node3D = _segments.get(parent_name, figure)
		parent.add_child(node)
		var from := _rest(skeleton, BONES[parent_name]) if BONES.has(parent_name) else Vector3.ZERO
		var along := _rest(skeleton, BONES[seg]) - from
		node.position = _hanging(along) if _is_limb(parent_name) else along
		if TIPS.has(seg):
			node.set_meta("tip", _hanging(_rest(skeleton, TIPS[seg]) - _rest(skeleton, BONES[seg])))
		_segments[seg] = node
		_segment_of[skeleton.find_bone(BONES[seg])] = seg
	figure.set_meta("segments", _segments)
	_hips = skeleton.find_bone(BONES.pelvis)
	_pelvis_rest = (_segments.pelvis as Node3D).position
	_find_still_pose(skeleton)
	for bone: int in skeleton.get_bone_count():
		if _segment_of.has(bone):
			_order.append(bone)

func _find_still_pose(skeleton: Skeleton3D) -> void:
	var hanging := {}
	for bone: int in skeleton.get_bone_count():
		var parent := skeleton.get_bone_parent(bone)
		var over: Quaternion = hanging.get(parent, Quaternion.IDENTITY)
		var bone_name := skeleton.get_bone_name(bone)
		var turn := over
		if bone_name.ends_with("UpperArm") or bone_name.ends_with("LowerArm") or bone_name.ends_with("Leg"):
			var tip := skeleton.find_bone(_next_joint(bone_name))
			turn = Quaternion(skeleton.get_bone_global_rest(tip).origin - skeleton.get_bone_global_rest(bone).origin, Vector3.DOWN) \
				if tip >= 0 else over
		elif bone_name.ends_with("Foot"):
			turn = Quaternion.IDENTITY
		hanging[bone] = turn
		_still_pose.append(over.inverse() * turn * _curl(bone_name, OPEN))

static func _next_joint(bone_name: String) -> String:
	return bone_name.replace("LowerArm", "Hand").replace("UpperArm", "LowerArm") if bone_name.ends_with("Arm") \
		else bone_name.replace("LowerLeg", "Foot").replace("UpperLeg", "LowerLeg")

static func _curl(bone_name: String, joints: Dictionary) -> Quaternion:
	for side: String in SIDES:
		var joint := bone_name.trim_prefix(SIDES[side])
		if joint != bone_name and joints.has(joint):
			return Quaternion(Vector3.BACK, joints[joint] * (-1.0 if side == "l" else 1.0))
	return Quaternion.IDENTITY

static func _is_limb(seg: String) -> bool:
	return seg.begins_with("upper_arm") or seg.begins_with("thigh")

static func _hanging(along: Vector3) -> Vector3:
	return Vector3(0, -along.length(), 0)

# Where a bone rests, in the figure's space
static func _rest(skeleton: Skeleton3D, bone: String) -> Vector3:
	return TURNED * skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin

func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	_quieten(skeleton)
	if breath > 0.0:
		_breathe(skeleton, delta)
	var turns := {}  # Bone -> how far the segments have turned it from the clip, in the model's space
	var clip := {}  # Bone -> its orientation in the clip
	for bone: int in _order:
		clip[bone] = skeleton.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	for bone: int in _order:
		var carried := _carried(skeleton, bone, turns)
		var segment: Node3D = _segments[_segment_of[bone]]
		var turn := carried * (TURNED.inverse() * segment.quaternion * _held(_segment_of[bone], segment.quaternion) * TURNED)
		turns[bone] = turn
		var parent := skeleton.get_bone_parent(bone)
		var over := skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
		skeleton.set_bone_pose_rotation(bone, (over.inverse() * turn * (clip[bone] as Quaternion)).normalized())

	if still > 0.0:
		_level_feet(skeleton, turns[_hips])
	for side: String in _grips:
		_close_hand(skeleton, side)

# Eases every bone from the clip to hanging still, and lets the hips down with the pelvis segment
func _quieten(skeleton: Skeleton3D) -> void:
	for bone: int in skeleton.get_bone_count():
		var amount := 1.0 if hushed.has(bone) else still
		if amount > 0.0:
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(_still_pose[bone], amount))
	var dropped := TURNED.inverse() * ((_segments.pelvis as Node3D).position - _pelvis_rest)
	skeleton.set_bone_pose_position(_hips, skeleton.get_bone_pose_position(_hips).lerp(skeleton.get_bone_rest(_hips).origin, still) + dropped)

func _breathe(skeleton: Skeleton3D, delta: float) -> void:
	_time += delta
	var rise := sin(_time * TAU / FigureIdle.BREATH_SECONDS)
	var chest := skeleton.find_bone("Chest")
	skeleton.set_bone_pose_rotation(chest, skeleton.get_bone_pose_rotation(chest) * Quaternion(Vector3.RIGHT, -0.02 * breath * rise))
	var head := skeleton.find_bone("Head")
	skeleton.set_bone_pose_rotation(head, skeleton.get_bone_pose_rotation(head) * Quaternion.from_euler(Vector3(0.02 * breath * rise, 0.09 * breath * sin(_time * 0.37), 0)))

func _level_feet(skeleton: Skeleton3D, hips: Quaternion) -> void:
	for side: String in SIDES:
		_face_bone(skeleton, skeleton.find_bone(SIDES[side] + "Foot"), hips, still)

func _close_hand(skeleton: Skeleton3D, side: String) -> void:
	_face_bone(skeleton, skeleton.find_bone(SIDES[side] + "Hand"), TURNED.inverse() * (_grips[side] as Quaternion), 1.0)
	for joint: String in CLOSED:
		var bone_name: String = SIDES[side] + joint
		skeleton.set_bone_pose_rotation(skeleton.find_bone(bone_name), _curl(bone_name, CLOSED))

# Turns a bone toward an orientation in the model's space
static func _face_bone(skeleton: Skeleton3D, bone: int, want: Quaternion, amount: float) -> void:
	var over := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp((over.inverse() * want).normalized(), amount))

# The stance gives way as a gesture takes the arm over
func _held(seg: String, gesture: Quaternion) -> Quaternion:
	if not stance.has(seg):
		return Quaternion.IDENTITY
	var amount := 1.0 - clampf(gesture.get_angle() / GESTURE_TAKES_OVER, 0.0, 1.0)
	return Quaternion.IDENTITY.slerp(Quaternion.from_euler(stance[seg]), amount)

func _carried(skeleton: Skeleton3D, bone: int, turns: Dictionary) -> Quaternion:
	var parent := skeleton.get_bone_parent(bone)
	while parent >= 0:
		if turns.has(parent):
			return turns[parent]
		parent = skeleton.get_bone_parent(parent)
	return Quaternion.IDENTITY
