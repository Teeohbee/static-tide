class_name WardWorld
extends RefCounted
# The ward as the game uses it: the set and its look, the decks to walk, the named locals and passers-by, Rui's shop,
# what marks the fishing spots, the koi and the sounds that come from places

const FIDGETS := {"rui": "stir", "hex": "visor"}
const KOI := 3
const KOI_REACH := 2.5
const KOI_GLOW := Color(0.9, 0.95, 1.0)

var root: Node3D
var ward_set: WardSet
var look: WardLook
var painter: WardPainter
var walk_map: WardDecks
var shop_map: WalkMap
var shop: Node3D
var regular: Node3D  # At the counter in it
var locals: Dictionary = {}
var markers: SpotMarkers
var koi_lights: Node3D

func _init(p_root: Node3D) -> void:
	root = p_root

func build() -> void:
	look = WardLook.new()
	look.name = "Look"
	root.add_child(look)
	ward_set = (load("res://world_v2/ward_set.tscn") as PackedScene).instantiate()
	root.add_child(ward_set)
	ward_set.hand_over_the_tug()
	walk_map = WardDecks.of_the_ward()
	_people()
	_bystanders()
	_shop()
	markers = SpotMarkers.new()
	markers.name = "SpotMarkers"
	root.add_child(markers)
	markers.build()
	_koi()
	_sounds()
	painter = WardPainter.new(look)
	root.add_child(painter)

func _place(figure: Node3D, at: Vector3, facing: float, person_name: String) -> Node3D:
	figure.name = person_name
	figure.position = at
	figure.rotation.y = facing
	root.add_child(figure)
	return figure

func _people() -> void:
	for id: String in WardPlaces.LOCALS:
		var figure := HarbourCast.play(id)
		locals[id] = _place(figure, WardPlaces.local(id), WardPlaces.LOCAL_FACING[id], id.capitalize())
		FigureIdle.attach(locals[id], FIDGETS[id])
		walk_map.add_person(WardPlaces.local(id))
	var passersby := WardPlaces.passersby()
	for id: String in passersby:
		var spot: Array = passersby[id]
		_place(HarbourCast.play(id), spot[0], spot[1], id.capitalize())
		walk_map.add_person(spot[0], 0.3)

func _bystanders() -> void:
	for spot: Array in WardPlaces.bystanders():
		_place(HarbourCast.bystander(spot[0], spot[1]), spot[2], spot[3], "%s%d" % [spot[0], spot[1]])

func _shop() -> void:
	shop = (load("res://world_v2/parts/baked/shop.tscn") as PackedScene).instantiate()
	shop.name = "RuiShop"
	shop.position = WardShop.ORIGIN
	root.add_child(shop)
	shop_map = WardShop.floor_map()
	regular = _place(HarbourCast.play("regular"), WardShop.at(WardShop.REGULAR + Vector3(0, 0.02, 0.0)), 0.0, "Regular")

# Faint glows that circle the lantern at night once the story frees the koi
func _koi() -> void:
	koi_lights = Node3D.new()
	koi_lights.name = "Koi"
	koi_lights.position = WardPlaces.SPOTS.canal
	koi_lights.visible = false
	root.add_child(koi_lights)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.albedo_color = Color(KOI_GLOW, 0.5)
	glow.albedo_texture = NightRig._radial_texture()
	for i in KOI:
		var koi := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(1.0, 2.0)
		quad.orientation = PlaneMesh.FACE_Y
		koi.mesh = quad
		koi.material_override = glow
		koi.transform = _koi_at(i)
		koi_lights.add_child(koi)

static func _koi_at(i: int) -> Transform3D:
	var a := i * TAU / KOI
	return Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * KOI_REACH, 0.06, sin(a) * KOI_REACH))

# The ending puts koi in place of the glows, nose to tail round the lantern
func show_koi_fish() -> void:
	if koi_lights.has_node("Fish0"):
		return
	for i in KOI:
		var koi := FishKit.make_koi_from_above(1.5)
		koi.name = "Fish%d" % i
		koi.transform = _koi_at(i)
		koi.rotate_object_local(Vector3.UP, PI / 2.0)
		koi_lights.add_child(koi)

func _sounds() -> void:
	var sounds := Node3D.new()
	sounds.name = "Sounds"
	root.add_child(sounds)
	for at: Vector3 in [WardPlan.on_a(1.5, 7.8, 1.6), WardPlan.on_b(7.5, 7.8, -1.6), Vector3(-6.0, 3.0, -3.0), WardPlan.on_b(12.0, 10.5, -1.5)]:
		sounds.add_child(SoundEmitters.make("neon", at))
	sounds.add_child(SoundEmitters.make("sizzle", WardPlaces.local("rui") + Vector3(0, 1.5, 0)))
	sounds.add_child(SoundEmitters.make("arcade", WardPlaces.LANDMARKS.arcade + Vector3(0, 2.0, 0)))
	sounds.add_child(SoundEmitters.make("roar", WardPlaces.LANDMARKS.drain + Vector3(0, 0.6, 0)))
	sounds.add_child(SoundEmitters.make("gulls", WardPlaces.SPOTS.estuary + Vector3(0, 8.0, 0)))
	sounds.add_child(SoundEmitters.make("city", Vector3(0, 30, -138)))
