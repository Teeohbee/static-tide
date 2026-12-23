class_name HarbourFigure
extends SkeletonModifier3D
# A harbour cast model standing in for a FigureKit figure: same facing, same "segments" for FigurePose and FigureIdle
# to turn. The model's own idle clip plays underneath, and each segment's turn is laid over it.

const MODELS := "res://assets/harbour_cast/characters/%s.glb"
const BONES := {
	"pelvis": "Hips", "torso": "Spine", "head": "Head",
	"upper_arm_l": "LeftUpperArm", "forearm_l": "LeftLowerArm", "upper_arm_r": "RightUpperArm", "forearm_r": "RightLowerArm",
	"thigh_l": "LeftUpperLeg", "shin_l": "LeftLowerLeg", "thigh_r": "RightUpperLeg", "shin_r": "RightLowerLeg",
}
const TIPS := {"forearm_l": "LeftHand", "forearm_r": "RightHand", "shin_l": "LeftFoot", "shin_r": "RightFoot"}
const GESTURE_TAKES_OVER := 0.6
const TURNED := Quaternion(0, 1, 0, 0)  # The models face +Z and figures face -Z

var stance := {}  # Segment -> how they hold themselves over the clip, as FigurePose turns
var _segments := {}
var _order: Array[int] = []  # Driven bones, parents first
var _segment_of := {}  # Bone -> segment

static func make(model: String) -> Node3D:
	var figure := Node3D.new()
	figure.name = "Figure"
	var body: Node3D = (load(MODELS % model) as PackedScene).instantiate()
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
	piece.transform = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse() * at
	attachment.add_child(piece)
	return piece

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
	for bone: int in skeleton.get_bone_count():
		if _segment_of.has(bone):
			_order.append(bone)

static func _is_limb(seg: String) -> bool:
	return seg.begins_with("upper_arm") or seg.begins_with("thigh")

static func _hanging(along: Vector3) -> Vector3:
	return Vector3(0, -along.length(), 0)

# Where a bone rests, in the figure's space
static func _rest(skeleton: Skeleton3D, bone: String) -> Vector3:
	return TURNED * skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin

func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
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
