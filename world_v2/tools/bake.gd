extends SceneTree
# Bakes the city behind Home and the night into world_v2/parts/baked, a mesh and a scene for each piece. Run it after
# changing world_v2/kit/ward_city.gd or what it draws with:
#   godot --headless --path . -s res://world_v2/tools/bake.gd

const PARTS := "res://world_v2/parts/baked/"
const SURFACE := "res://world_v2/look/ward_surface.tres"
const NOISE := "res://world_v2/look/ward_noise.res"
const SWAY_MARGIN := 1.0
const CROWD_MARGIN := 6.0

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(PARTS)
	if not ResourceLoader.exists(NOISE) or "--noise" in OS.get_cmdline_user_args():
		ResourceSaver.save(WardNoise.make(), NOISE, ResourceSaver.FLAG_COMPRESS)
	_pour(WardCity.build, 1339484944, 986)
	_pour(WardCity.wheel, 77, 1210, "wheel")
	_pour(WardCity.tram, 77, 1300, "tram")
	_pour(WardCity.airship, 77, 1400, "airship")
	quit()

func _pour(build: Callable, seed_value: int, first_id: int, whole := "") -> void:
	var kit := WardKit.new(seed_value)
	kit.next_id = first_id
	build.call(kit)
	for part_name: String in kit.parts:
		var part: WardMesher.Part = kit.parts[part_name]
		if not part.points.is_empty():
			_save_piece(kit, part, whole if part_name == "loose" else part_name)

func _save_piece(kit: WardKit, part: WardMesher.Part, saved: String) -> void:
	var path := PARTS + saved
	ResourceSaver.save(kit.mesh_of(part.name), path + ".res", ResourceSaver.FLAG_COMPRESS)
	var piece := WardPiece.new()
	piece.name = saved.to_pascal_case()
	piece.mesh = load(path + ".res")
	piece.material_override = load(SURFACE)
	piece.glows = part.glows
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.extra_cull_margin = CROWD_MARGIN if saved == "city_crowd" else SWAY_MARGIN
	piece.layers = WardLook.CITY_LAYER
	var packed := PackedScene.new()
	packed.pack(piece)
	ResourceSaver.save(packed, path + ".tscn")
	piece.free()
	print("%-16s %6d vertices %6d triangles %3d lamps" % [saved, part.points.size(), part.indices.size() / 3.0, part.glows.size() / 8.0])
