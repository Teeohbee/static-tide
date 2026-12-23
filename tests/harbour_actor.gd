class_name HarbourActor
extends RefCounted
# One of the harbour cast under test, read from where the model's bones really are

var figure: Node3D
var idle: FigureIdle  # Null for anyone who only plays their clip
var _bones := {}
var _was := {}

func _init(p_figure: Node3D) -> void:
	figure = p_figure
	idle = figure.get_node_or_null("Idle")

# Rui or Hex on their own, put together as WardWorld does
static func local(suite: GdUnitTestSuite, id: String) -> HarbourActor:
	var made: Node3D = suite.auto_free(HarbourCast.play(id))
	suite.add_child(made)
	FigureIdle.attach(made, WardWorld.FIDGETS[id], 3)
	var actor := HarbourActor.new(made)
	await actor.mark()
	return actor

# Remembers how they stand now, for turned() to measure from
func mark() -> void:
	for bone: String in ["Head", "Chest", "RightUpperArm", "RightHand"]:
		at(bone)
	for i: int in 3:
		await figure.get_tree().process_frame
	for bone: String in _bones:
		_was[bone] = at(bone)

# A bone in the figure's own space
func at(bone: String) -> Transform3D:
	if not _bones.has(bone):
		var attachment := BoneAttachment3D.new()
		HarbourFigure.skeleton_of(figure).add_child(attachment)
		attachment.bone_name = bone
		_bones[bone] = attachment
	return figure.global_transform.affine_inverse() * (_bones[bone] as BoneAttachment3D).global_transform

# How far a bone has turned since mark(): pitch, yaw, roll about the figure's axes
func turned(bone: String) -> Vector3:
	return (at(bone).basis * (_was[bone] as Transform3D).basis.inverse()).orthonormalized().get_euler()

func swung(bone: String) -> float:
	return at(bone).basis.get_rotation_quaternion().angle_to((_was[bone] as Transform3D).basis.get_rotation_quaternion())

func moved(bone: String) -> Vector3:
	return at(bone).origin - (_was[bone] as Transform3D).origin

# Lets the game run, calling watch after each frame
func run(seconds: float, watch := Callable()) -> void:
	for frame: int in roundi(seconds * 60.0):
		await figure.get_tree().process_frame
		if watch.is_valid():
			watch.call()
