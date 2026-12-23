class_name HarbourCast
extends RefCounted
# Who in the ward is played by which harbour model, and what they keep of their own

const LADLE_UP := {"upper_arm_r": Vector3(0.25, 0, 0.12), "forearm_r": Vector3(1.75, 0, -0.1)}

# Auntie Rui: a ladle locked into the wrist of her mechanical arm, and her noodle-stall apron
static func rui() -> Node3D:
	var figure := HarbourFigure.make("TrawlerBoss")
	(figure.find_children("*_GaffHook", "MeshInstance3D", true, false)[0] as MeshInstance3D).visible = false
	var skeleton := HarbourFigure.skeleton_of(figure)
	(skeleton.get_node("Rig") as HarbourFigure).stance = LADLE_UP
	var wrist := skeleton.get_bone_global_rest(skeleton.find_bone("RightHand")).origin
	var elbow := skeleton.get_bone_global_rest(skeleton.find_bone("RightLowerArm")).origin
	var along := (elbow - wrist).normalized()
	var grip := Basis(along.cross(Vector3.BACK).normalized(), along, Vector3.BACK)
	var material := HarbourProps.material()
	HarbourFigure.hold(figure, "RightHand", HarbourProps.ladle(), material, Transform3D(grip.orthonormalized(), wrist))
	HarbourFigure.hold(figure, "Chest", HarbourProps.apron("Bib", 1.24, 0.94, 0.24, 0.32, 0.235), material, Transform3D.IDENTITY)
	HarbourFigure.hold(figure, "Hips", HarbourProps.apron("Skirt", 0.95, 0.42, 0.36, 0.52, 0.245), material, Transform3D.IDENTITY)
	return figure
