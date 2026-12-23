class_name HarbourCast
extends RefCounted
# Who in the ward is played by which harbour model, and what they keep of their own

const LADLE_UP := {"upper_arm_r": Vector3(0.25, 0, 0.12), "forearm_r": Vector3(1.75, 0, -0.1)}

# The player: the angler's jacket dyed mustard, a teal scarf, and the game's own rod in place of the model's
static func fisher() -> Node3D:
	var figure := HarbourFigure.make("NeonAngler")
	_put_away(figure, "FibreRod")
	HarbourFigure.dye(figure, "jacket", HarbourProps.MUSTARD)
	HarbourFigure.hold(figure, "Neck", HarbourProps.scarf(HarbourProps.TEAL, 1.455), HarbourProps.material(), Transform3D.IDENTITY)
	return figure

static func _put_away(figure: Node3D, piece: String) -> void:
	(figure.find_children("*_" + piece, "MeshInstance3D", true, false)[0] as MeshInstance3D).visible = false

# Auntie Rui: a ladle locked into the wrist of her mechanical arm, and her noodle-stall apron
static func rui() -> Node3D:
	var figure := HarbourFigure.make("TrawlerBoss")
	_put_away(figure, "GaffHook")
	var skeleton := HarbourFigure.skeleton_of(figure)
	HarbourFigure.rig_of(figure).stance = LADLE_UP
	var wrist := skeleton.get_bone_global_rest(skeleton.find_bone("RightHand")).origin
	var elbow := skeleton.get_bone_global_rest(skeleton.find_bone("RightLowerArm")).origin
	var along := (elbow - wrist).normalized()
	var grip := Basis(along.cross(Vector3.BACK).normalized(), along, Vector3.BACK)
	var material := HarbourProps.material()
	HarbourFigure.hold(figure, "RightHand", HarbourProps.ladle(), material, Transform3D(grip.orthonormalized(), wrist))
	HarbourFigure.hold(figure, "Chest", HarbourProps.apron("Bib", 1.24, 0.94, 0.24, 0.32, 0.235), material, Transform3D.IDENTITY)
	HarbourFigure.hold(figure, "Hips", HarbourProps.apron("Skirt", 0.95, 0.42, 0.36, 0.52, 0.245), material, Transform3D.IDENTITY)
	return figure
