class_name HarbourCast
extends RefCounted
# Who in the ward is played by which harbour model, and what they keep of their own

const LADLE_UP := {"upper_arm_r": Vector3(0.25, 0, 0.12), "forearm_r": Vector3(1.75, 0, -0.1)}

# By the names the ward knows them by
static func play(id: String) -> Node3D:
	match id:
		"rui": return rui()
		"hex": return hex()
		"courier": return pell()
		"bo": return bo()
		"watcher": return HarbourLocals.ines()
		"yuki": return HarbourLocals.yuki()
		"regular": return HarbourLocals.sefa()
	return null

# The player: the angler's jacket dyed mustard, a teal scarf, and the game's own rod in place of the model's
static func fisher() -> Node3D:
	var figure := HarbourFigure.make("NeonAngler")
	_put_away(figure, "FibreRod")
	HarbourFigure.dye(figure, "jacket", HarbourProps.MUSTARD)
	HarbourFigure.hold(figure, "Neck", HarbourProps.scarf(HarbourProps.TEAL, 1.455), HarbourProps.material(), Transform3D.IDENTITY)
	return figure

# Hex: the diver, her green visor pushed up on her brow and what's left of the green in her hair
static func hex() -> Node3D:
	var figure := HarbourFigure.make("DeepDiver")
	HarbourFigure.repaint(figure, func(bone: String, colour: Color, at: Vector3) -> Color:
		var streak := bone == "Head" and at.y > 1.6 and at.x > 0.015 and at.x < 0.075 and colour.s < 0.15
		return HarbourProps.HEX_GREEN.darkened(0.25 if colour.v < 0.56 else 0.0) if streak else colour)
	var visor := HarbourProps.visor()
	HarbourFigure.hold(figure, "Head", visor.band, HarbourProps.material(), Transform3D.IDENTITY)
	HarbourFigure.hold(figure, "Head", visor.lens, HarbourProps.lamp(HarbourProps.HEX_GREEN), Transform3D.IDENTITY)
	return figure

# Pell: the courier, a satchel across the body and a rust cap clipped to its strap
static func pell() -> Node3D:
	var figure := HarbourFigure.make("NetRunner")
	HarbourFigure.hold(figure, "Chest", HarbourProps.satchel_strap(), HarbourProps.material(), Transform3D.IDENTITY)
	HarbourFigure.hold(figure, "Hips", HarbourProps.satchel(), HarbourProps.material(), Transform3D(Basis(Vector3.UP, -PI / 2.0 + 0.25), Vector3(-0.225, 0.86, 0.0)))
	HarbourFigure.hold(figure, "Chest", HarbourProps.cap(), HarbourProps.material(), Transform3D(Basis.from_euler(Vector3(1.2, -0.35, 0.3)), Vector3(-0.1, 1.17, 0.145)))
	return figure

# Old Bo: the drifter, gone grey down the plaits, with a transistor radio round his neck
static func bo() -> Node3D:
	var figure := HarbourFigure.make("SwampDrifter")
	HarbourFigure.repaint(figure, func(bone: String, colour: Color, at: Vector3) -> Color:
		if colour.s > 0.4 or colour.v > 0.3 or at.y < 1.12 or not bone in ["Head", "Neck", "Chest"]:
			return colour
		return colour.lerp(HarbourProps.GREY_HAIR, clampf((1.62 - at.y) * 2.6, 0.0, 0.9)))
	var radio := HarbourProps.radio()
	HarbourFigure.hold(figure, "Chest", radio.case, HarbourProps.material(), Transform3D.IDENTITY)
	HarbourFigure.hold(figure, "Chest", radio.dial, HarbourProps.lamp(HarbourProps.AMBER), Transform3D.IDENTITY)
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
