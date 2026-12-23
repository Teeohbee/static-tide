class_name Ashore
extends RefCounted
# Tying up and going ashore: the mooring the barge is held at, the gangplank, the fisher on the quay, Rui's shop
# door and where Rui stands. The ward holds one as `shore`; WalkMode drives it.

const DOCK_RADIUS := 3.0  # How close the barge has to be to a mooring to tie up

var ward: Ward
var walker: Walker
var gangplank: MeshInstance3D
var dock := ""  # The mooring the barge is tied up at while the fisher walks, or ""
var inside := false  # In Rui's shop
var rui_stall: Vector3
var rui_in_shop := false
var plank_top := Vector3.ZERO  # Where the gangplank meets the barge's deck
var plank_foot := Vector3.ZERO  # And the quay

func _init(shore_ward: Ward) -> void:
	ward = shore_ward
	walker = Walker.new()
	walker.name = "Walker"
	walker.visible = false
	ward.add_child(walker)
	gangplank = MeshInstance3D.new()
	gangplank.name = "Gangplank"
	gangplank.mesh = BoxMesh.new()
	gangplank.material_override = WardBuilder.flat_material(Color(0.24, 0.16, 0.1), 0.85)
	gangplank.top_level = true
	gangplank.visible = false
	ward.add_child(gangplank)
	rui_stall = ward.builder.locals.rui.global_position
	_show_the_shop()

func is_ashore() -> bool:
	return dock != ""

func nearest_dock() -> String:
	var barge := ward.barge
	for id: String in WardPlaces.DOCKS:
		var p: Vector3 = WardPlaces.DOCKS[id].barge
		if Vector2(p.x, p.z).distance_to(Vector2(barge.position.x, barge.position.z)) < DOCK_RADIUS:
			return id
	return ""

# Ties the barge up at a mooring, runs the gangplank out, puts the fisher on the quay and hands them the controls
func go(to_dock: String) -> void:
	tie_up(to_dock)
	ward._set_mode(Ward.Mode.WALK)
	ward.camera_rig.yaw = ward.camera_rig.clear_yaw(walker.heading)
	ward.snap_camera()
	ward.hud.show_place(to_dock, WardPlaces.DOCKS[to_dock].name)

# The barge held at the mooring, the gangplank out and the fisher standing at its foot
func tie_up(to_dock: String) -> void:
	var d: Dictionary = WardPlaces.DOCKS[to_dock]
	var barge := ward.barge
	dock = to_dock
	barge.position = d.barge
	barge.heading = d.heading
	barge.velocity = Vector3.ZERO
	barge.can_move = false
	barge.fisher.visible = false
	var out: Vector3 = d.step - d.barge
	out.y = 0
	out = out.normalized()
	var start: Vector3 = d.barge + out * (Barge.TRANSOM - 0.2 if absf(out.dot(barge.forward())) > 0.7 else 1.3) + Vector3(0, 1.0, 0)
	var end: Vector3 = d.step - out * 0.25 + Vector3(0, 0.03, 0)
	(gangplank.mesh as BoxMesh).size = Vector3(0.75, 0.06, start.distance_to(end) + 0.3)
	gangplank.global_transform = Transform3D(Basis.looking_at(end - start), (start + end) / 2.0)
	gangplank.visible = true
	walker.visible = true
	walker.place(ward.builder.walk_map, d.step, atan2(-out.x, -out.z))
	plank_top = start
	plank_foot = walker.position

func board() -> void:
	if inside:
		leave_shop()
	walker.visible = false
	gangplank.visible = false
	ward.barge.fisher.visible = true
	ward.barge.can_move = true
	dock = ""
	ward._set_mode(Ward.Mode.ROAM)
	ward.snap_camera()

func reset() -> void:
	if is_ashore():
		board()

func enter_shop() -> void:
	Audio.play_cue("door")
	inside = true
	_show_the_shop()
	_set_weather_indoors(true)
	walker.place(ward.builder.shop_map, WardShop.at(WardShop.DOOR), 0.0)
	ward.camera_rig.yaw = 0.0
	ward.snap_camera()
	ward.hud.show_place("rui_shop", "Auntie Rui's")
	if not rui_in_shop:
		ward.hud.toast("Rui's out front at her stall till night.", 4.0)

func leave_shop() -> void:
	Audio.play_cue("door")
	inside = false
	_show_the_shop()
	_set_weather_indoors(false)
	walker.place(ward.builder.walk_map, WardPlaces.on_front_b(10.5, 1.7, WardPlaces.GALLERY_B_Y), WardPlaces.FACING_OUT_B)
	ward.camera_rig.yaw = ward.camera_rig.clear_yaw(ward.walker.heading)
	ward.snap_camera()

# One Rui: behind her counter at night, otherwise at her stall, facing the door or the water
func place_rui(force := false) -> void:
	var in_shop := Locals.rui_in_shop(GameState.phase())
	if in_shop == rui_in_shop and not force:
		return
	rui_in_shop = in_shop
	_show_the_shop()
	ward.builder.locals.rui.global_position = WardShop.at(WardShop.RUI_SPOT) if in_shop else rui_stall
	ward.local_idle("rui").face(PI if in_shop else WardPlaces.LOCAL_FACING.rui, true)

# The shop's one room hangs high over the open water, so it and whoever's in it are there only while the fisher is
func _show_the_shop() -> void:
	ward.builder.shop.visible = inside
	ward.builder.regular.visible = inside
	ward.builder.locals.rui.visible = inside or not rui_in_shop

# Inside, the rain stops falling past the camera and goes quiet on the roof
func _set_weather_indoors(on: bool) -> void:
	ward.look.indoors = on
	Ambience.set_indoors(on)
	SoundEmitters.mix(ward.get_tree(), on, ward._storm)
