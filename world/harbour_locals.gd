class_name HarbourLocals
extends RefCounted
# The regulars with no model of their own, cut by HarbourTailor to stand beside the eight

const INES_SKIN := Color("8a5a42")
const YUKI_SKIN := Color("c99b7a")
const SEFA_SKIN := Color("7d4f35")
const INK_HAIR := Color("241c20")
const BROWN_HAIR := Color("33261f")
const BOTTLE := Color("2f4a38")
const SEFA_SITS := Vector3(0, 0.6, 0.05)  # His hips on the stool, back far enough for his knees to clear the counter
const DENIM := Color("3d5468")

# Ines: a long oxblood coat, collar up, shades day and night, and binoculars for the canal
static func ines() -> Node3D:
	var cut := HarbourTailor.new(1.02, 0.94)
	cut.print_on("coat_matte", HarbourPrints.herringbone(HarbourProps.OXBLOOD.lightened(0.1), HarbourProps.OXBLOOD.darkened(0.25)))
	cut.print_on("flares_matte", HarbourPrints.corduroy(Color("4a3a30")))
	cut.print_on("shirt_matte", HarbourPrints.knit(HarbourProps.CREAM, Color("b8792c"), HarbourProps.OXBLOOD))
	cut.head("long", INES_SKIN)
	cut.hands(INES_SKIN)
	cut.legs("flares_matte", Color.WHITE, 0.098)
	cut.boots(Color("2c1c18"), Color("120d0c"))
	cut.bodice("shirt_matte", Color.WHITE)
	cut.bodice("coat_matte", Color.WHITE, 0.016, Vector2(0.75, 0.16))
	cut.skirts("coat_matte", Color.WHITE, 0.016, 0.33, 0.085, 0.16, Color(0.7, 0.66, 0.62))
	cut.sleeves("coat_matte", Color.WHITE, Color(0.72, 0.68, 0.66), 1.04)
	cut.collar("coat_matte", Color(0.86, 0.84, 0.84), 0.13, 0.85)
	cut.belt(Color("2c1c18"), Color("b18b49"), 0.022)
	cut.hair(BROWN_HAIR, 1.525, 1.66, 0.012, 1.14)
	var figure := cut.sew("Ines")
	_wear(figure, "Head", HarbourProps.shades(), cut.tall)
	var glasses := HarbourProps.binoculars()
	_stand(figure, {"torso": Vector3(-0.05, 0, 0), "head": Vector3(-0.08, 0.12, 0), "thigh_l": Vector3(0.12, 0, -0.07), "shin_l": Vector3(-0.12, 0, 0),
		"thigh_r": Vector3(-0.05, 0, 0.07), "upper_arm_l": Vector3(-0.15, 0, -0.16), "forearm_l": Vector3(0.55, 0, 0.25)})
	HarbourFigure.grip(figure, "r", Vector3(0.055, 1.2, -0.27) * cut.tall, Vector3(0, 0.45, -1), Vector3(0.6, -0.6, 0.3))
	var along := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.02, 0))
	HarbourFigure.put_in_hand(figure, "r", glasses.body, HarbourProps.material(), along)
	HarbourFigure.put_in_hand(figure, "r", glasses.lenses, HarbourProps.lamp(HarbourProps.TEAL_LIGHT), along)
	return figure

# Yuki: long dark hair, a mustard scarf and a bottle-green coat, with a tin of feed for her mum's koi
static func yuki() -> Node3D:
	var cut := HarbourTailor.new(0.95, 0.9)
	cut.print_on("coat_matte", HarbourPrints.corduroy(BOTTLE.lightened(0.08)))
	cut.print_on("flares_matte", HarbourPrints.plaid(Color("7a4326"), Color("4f2a1c"), Color("d2a24a")))
	cut.print_on("shirt_matte", HarbourPrints.knit(HarbourProps.CREAM, HarbourProps.RUST, BOTTLE))
	cut.head("round", YUKI_SKIN)
	cut.hands(YUKI_SKIN)
	cut.legs("flares_matte", Color.WHITE, 0.112)
	cut.boots(Color("7a3b22"), HarbourProps.CREAM.darkened(0.2))
	cut.bodice("shirt_matte", Color.WHITE)
	cut.bodice("coat_matte", Color.WHITE, 0.018, Vector2(0.6, 0.1))
	cut.skirts("coat_matte", Color.WHITE, 0.018, 0.62, 0.06, 0.1, HarbourProps.CREAM)
	cut.sleeves("coat_matte", Color.WHITE, HarbourProps.CREAM, 1.06)
	cut.hair(INK_HAIR, 1.1, 1.645, 0.006, 0.9)
	var figure := cut.sew("Yuki")
	_wear(figure, "Neck", HarbourProps.scarf(HarbourProps.MUSTARD, 1.43), cut.tall)
	_stand(figure, {"torso": Vector3(-0.04, 0.05, 0), "head": Vector3(-0.3, 0, 0.04), "thigh_l": Vector3(0.03, 0, -0.04), "thigh_r": Vector3(0.1, 0, 0.06), "shin_r": Vector3(-0.14, 0, 0)})
	var tin := Vector3(-0.05, 1.03, -0.27) * cut.tall
	HarbourFigure.grip(figure, "l", tin + Vector3(-0.035, 0, 0), Vector3(0.1, 1, -0.1), Vector3(-0.6, -0.5, 0.4))
	HarbourFigure.grip(figure, "r", tin + Vector3(0.07, 0.13, 0.0), Vector3(-0.8, 0.5, -0.2), Vector3(0.7, -0.3, 0.3))
	HarbourFigure.put_in_hand(figure, "l", HarbourProps.feed_tin(), HarbourProps.material())
	return figure

# Sefa: a docker in a brimmed hat and a rust work coat, sat at Rui's counter
static func sefa() -> Node3D:
	var cut := HarbourTailor.new(1.06, 1.12)
	cut.print_on("coat_matte", HarbourPrints.plaid(HarbourProps.RUST, Color("6d2f1b"), Color("d9a441")))
	cut.print_on("flares_matte", HarbourPrints.corduroy(DENIM))
	cut.print_on("shirt_matte", HarbourPrints.knit(Color("c9a24a"), Color("7a4326"), HarbourProps.CREAM))
	cut.head("broad", SEFA_SKIN)
	cut.hands(SEFA_SKIN)
	cut.legs("flares_matte", Color.WHITE, 0.088)
	cut.boots(Color("5a3a22"), Color("1c1614"))
	cut.bodice("shirt_matte", Color.WHITE)
	cut.bodice("coat_matte", Color.WHITE, 0.016, Vector2(0.65, 0.22))
	cut.skirts("coat_matte", Color.WHITE, 0.016, 0.85, 0.01, 0.22, Color("4a2417"))
	cut.sleeves("coat_matte", Color.WHITE, Color("4a2417"), 1.1)
	cut.collar("coat_matte", Color(0.7, 0.62, 0.6), 0.05, 0.75)
	cut.hair(INK_HAIR, 1.52, 1.69, 0.0, 0.9)
	var figure := cut.sew("Sefa")
	_wear(figure, "Head", HarbourProps.brimmed_hat(), cut.tall)
	_stand(figure, {"torso": Vector3(-0.2, 0, 0), "head": Vector3(0.05, -0.1, 0), "thigh_l": Vector3(1.42, 0.75, 0), "shin_l": Vector3(-1.45, 0, 0), "thigh_r": Vector3(1.42, -0.75, 0), "shin_r": Vector3(-1.55, 0, 0)})
	(figure.get_meta("segments").pelvis as Node3D).position = SEFA_SITS
	HarbourFigure.grip(figure, "l", Vector3(-0.09, 0.94, -0.36), Vector3(0, 1, 0), Vector3(-0.8, -0.5, 0.2))
	HarbourFigure.grip(figure, "r", Vector3(0.1, 1.03, -0.34), Vector3(-0.5, -0.8, -0.3), Vector3(0.8, -0.4, 0.2))
	HarbourFigure.put_in_hand(figure, "l", HarbourProps.noodle_bowl(), HarbourProps.material())
	HarbourFigure.put_in_hand(figure, "r", HarbourProps.chopsticks(), HarbourProps.material())
	return figure

# Something modelled in the angler's measure, worn on someone of another height
static func _wear(figure: Node3D, bone: String, piece: Mesh, tall: float) -> void:
	HarbourFigure.hold(figure, bone, piece, HarbourProps.material(), Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * tall), Vector3.ZERO))

static func _stand(figure: Node3D, pose: Dictionary) -> void:
	var rig := HarbourFigure.rig_of(figure)
	rig.still = 1.0
	rig.breath = 1.0
	FigurePose.apply(figure, pose)
