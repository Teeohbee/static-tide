class_name FishRises
extends Node3D
# Fish breaking the surface at the spot you're sailing up to: a dark back rolling over and the rings it leaves. It says
# what FishDb says. Water where nothing feeds is still; where the everyday fish feed, one shows now and then; and it's
# lively when something is in that only comes at some hours, seasons or weathers. Never which fish or how many kinds:
# that's what the sonar is for.

enum Feeding { STILL, STEADY, LIVELY }

const SHADER := preload("res://world/look/water/fish_rise.gdshader")
const PAUSES := {Feeding.STEADY: Vector2(5.0, 8.0), Feeding.LIVELY: Vector2(1.2, 2.4)}  # Seconds between rises
const WATCHED_FROM := 40.0
const REACH := 6.0
const NEAREST := 1.0
const BARGE_CLEARANCE := 3.8  # Clear of the hull whichever way it lies
const CLEARANCE := 1.2
const SECONDS := 2.2
const ROLL_SECONDS := 0.9
const ROLL_METRES := 1.8
const ROLL_HEIGHT := 0.6
const BACK_SIZE := 1.7
const RING_METRES := 2.6
const WATER_Y := 0.035
const POOL := 3

static var _back_mesh: Mesh
static var _back_material: StandardMaterial3D

var count := 0
var last_at := Vector3.ZERO
var _rng := RandomNumberGenerator.new()
var _wait := 1.0
var _pool: Array[Node3D] = []

func _init() -> void:
	_rng.randomize()
	for k in POOL:
		var rise := _make_rise()
		add_child(rise)
		_pool.append(rise)

static func feeding(spot: String, hour: float, caught: Dictionary, flags: Dictionary, conditions: Dictionary) -> Feeding:
	var fish := FishDb.candidates(spot, hour, caught, flags, conditions).filter(func(f: Dictionary) -> bool: return f.kind == "fish")
	if fish.is_empty():
		return Feeding.STILL
	return Feeding.LIVELY if fish.any(_comes_and_goes) else Feeding.STEADY

static func _comes_and_goes(fish: Dictionary) -> bool:
	return fish.time != "any" or fish.has("seasons") or fish.has("weather") or fish.has("requires_flag")

func advance(delta: float, barge_at: Vector3, fishing_at: String, showing: bool) -> void:
	for rise in _pool:
		if rise.visible:
			_play(rise, delta)
	if not showing:
		for rise in _pool:
			rise.visible = false
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0
	var spot := _nearest(barge_at)
	if spot == "" or spot == fishing_at:
		return
	var now := feeding(spot, GameState.hour, GameState.caught, GameState.flags, GameState.conditions())
	if now == Feeding.STILL:
		return
	_wait = _rng.randf_range(PAUSES[now].x, PAUSES[now].y)
	_rise_at(WardBuilder.SPOTS[spot], barge_at)

func _nearest(barge_at: Vector3) -> String:
	var nearest := ""
	var best := WATCHED_FROM
	for spot: String in WardBuilder.SPOTS:
		var away: float = barge_at.distance_to(WardBuilder.SPOTS[spot])
		if away < best:
			best = away
			nearest = spot
	return nearest

func _rise_at(centre: Vector3, barge_at: Vector3) -> void:
	var spare := _pool.find_custom(func(rise: Node3D) -> bool: return not rise.visible)
	if spare == -1:
		return
	for attempt in 12:
		var at := centre + Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU) * _rng.randf_range(NEAREST, REACH)
		if at.distance_to(barge_at) <= BARGE_CLEARANCE or not WardBuilder.in_water(at, CLEARANCE):
			continue
		var rise := _pool[spare]
		rise.position = at
		rise.rotation.y = _rng.randf() * TAU
		rise.set_meta("age", 0.0)
		rise.visible = true
		_play(rise, 0.0)
		count += 1
		last_at = at
		return

func _play(rise: Node3D, delta: float) -> void:
	var age: float = rise.get_meta("age") + delta
	rise.set_meta("age", age)
	rise.visible = age < SECONDS
	var roll := clampf(age / ROLL_SECONDS, 0.0, 1.0)
	var back: Node3D = rise.get_node("Back")
	back.visible = roll < 1.0
	back.position = Vector3((roll - 0.5) * ROLL_METRES, sin(roll * PI) * ROLL_HEIGHT - 0.4, 0)
	back.rotation.z = lerpf(0.5, -0.6, roll)
	(rise.get_node("Rings") as MeshInstance3D).set_instance_shader_parameter(&"age", clampf(age / SECONDS, 0.0, 1.0))

static func _make_rise() -> Node3D:
	var rise := Node3D.new()
	rise.visible = false
	var back := MeshInstance3D.new()
	back.name = "Back"
	back.mesh = _back()
	back.scale = Vector3.ONE * BACK_SIZE
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rise.add_child(back)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * RING_METRES * 2.0
	var rings := MeshInstance3D.new()
	rings.name = "Rings"
	rings.mesh = plane
	rings.material_override = _rings_material()
	rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rings.position.y = WATER_Y
	rise.add_child(rings)
	return rise

static var _shared_rings: ShaderMaterial

static func _rings_material() -> ShaderMaterial:
	if _shared_rings == null:
		_shared_rings = ShaderMaterial.new()
		_shared_rings.shader = SHADER
	return _shared_rings

# Any fish's back: one shape for all of them, nose along +x, with a fin and a tail
static func _back() -> Mesh:
	if _back_mesh != null:
		return _back_mesh
	_back_material = StandardMaterial3D.new()
	_back_material.vertex_color_use_as_albedo = true
	_back_material.roughness = 0.2
	_back_material.metallic = 0.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(0.3, 0.39, 0.45))
	st.append_from(DistrictKit.ball(0.5, 8), 0, DistrictKit.at(Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.32, 0.26)))
	for fin: Array in [[Vector3(-0.02, 0.18, 0), Vector3(0.22, 0.2, 0.03)], [Vector3(-0.52, 0.03, 0), Vector3(0.16, 0.34, 0.03)]]:
		var blade := PrismMesh.new()
		blade.left_to_right = 0.1
		blade.size = fin[1]
		st.append_from(blade, 0, DistrictKit.at(fin[0]))
	_back_mesh = st.commit()
	_back_mesh.surface_set_material(0, _back_material)
	return _back_mesh
