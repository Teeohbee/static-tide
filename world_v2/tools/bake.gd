extends SceneTree
# Bakes the kit into world_v2/parts/baked (a mesh and a scene for each piece) and puts them together as
# world_v2/ward_set.tscn. Run it after changing anything in world_v2/kit:
#   godot --headless --path . -s res://world_v2/tools/bake.gd

const PARTS := "res://world_v2/parts/baked/"
const SURFACE := "res://world_v2/look/ward_surface.tres"
const NOISE := "res://world_v2/look/ward_noise.res"
const CITY_PARTS := ["city_wall", "city_towers", "city_front", "city_crowd", "wheel", "tram", "airship"]
const SWAY_MARGIN := 1.0
const CROWD_MARGIN := 6.0

var _set_root := Node3D.new()

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(PARTS)
	if not ResourceLoader.exists(NOISE) or "--noise" in OS.get_cmdline_user_args():
		ResourceSaver.save(WardNoise.make(), NOISE, ResourceSaver.FLAG_COMPRESS)
	_set_root.name = "WardSet"
	_set_root.set_script(load("res://world_v2/ward_set.gd"))
	_pour(WardPlan.build, 77, 1)
	_pour(WardMore.build, 101, 950)
	for spot: String in WardPlaces.SPOTS:
		_pour(WardMarks.build.bind(spot), 7, 1500, "mark_" + spot, false)
	_pour(WardShop.build, 11, 1700, "shop", false)
	_pour(WardTug.build, 5, 700, "tug")
	_pour(WardPlan.carriage, 77, 1100, "carriage")
	_pour(WardPlan.fan, 77, 1150, "fan")
	_pour(WardPlan.turbine, 77, 1180, "turbine")
	_pour(WardCity.wheel, 77, 1210, "wheel")
	_pour(WardCity.tram, 77, 1300, "tram")
	_pour(WardCity.airship, 77, 1400, "airship")
	var packed := PackedScene.new()
	packed.pack(_set_root)
	print("ward_set.tscn: ", error_string(ResourceSaver.save(packed, "res://world_v2/ward_set.tscn")))
	_set_root.free()
	var footprints := WardFootprints.of_decks(WardSolids.of_the_ward(), WardDecks.of_the_ward(false))
	print("ward_footprints.res: ", error_string(ResourceSaver.save(footprints, WardDecks.FOOTPRINTS, ResourceSaver.FLAG_COMPRESS)))
	quit()

func _pour(build: Callable, seed_value: int, first_id: int, whole := "", in_the_set := true) -> void:
	var kit := WardKit.new(seed_value)
	kit.next_id = first_id
	kit.on_the_boat = whole == "tug"
	build.call(kit)
	for part_name: String in kit.parts:
		var part: WardMesher.Part = kit.parts[part_name]
		if part.points.is_empty():
			continue
		var saved := whole if part_name == "loose" else part_name
		_save_piece(kit, part, saved, in_the_set)

func _save_piece(kit: WardKit, part: WardMesher.Part, saved: String, in_the_set: bool) -> void:
	var path := PARTS + saved
	var mesh := kit.mesh_of(part.name)
	ResourceSaver.save(mesh, path + ".res", ResourceSaver.FLAG_COMPRESS)
	var piece := WardPiece.new()
	piece.name = saved.to_pascal_case()
	piece.mesh = load(path + ".res")
	piece.material_override = load(SURFACE)
	piece.glows = part.glows
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.extra_cull_margin = CROWD_MARGIN if saved == "city_crowd" else SWAY_MARGIN
	if saved in CITY_PARTS:
		piece.layers = WardLook.CITY_LAYER
	var packed := PackedScene.new()
	packed.pack(piece)
	ResourceSaver.save(packed, path + ".tscn")
	piece.free()
	for i in (3 if saved == "tram" else 1) if in_the_set else 0:
		var placed: Node3D = (load(path + ".tscn") as PackedScene).instantiate()
		placed.transform = part.frame
		if saved == "tram":
			placed.name = "Tram%d" % (i + 1)
		_set_root.add_child(placed)
		placed.owner = _set_root
	print("%-16s %6d vertices %6d triangles %3d lamps" % [saved, part.points.size(), part.indices.size() / 3.0, part.glows.size() / 8.0])
