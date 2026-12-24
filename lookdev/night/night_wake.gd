class_name NightWake
extends BargeWake
# The wake laid over the swell, wider and whiter in a storm, and the sheets of water the bow throws when it digs in

const LIFT := 0.05
const SPLASHES := 2
const DROPS := 90

var sea: NightSea
var weather: NightWeather
var light := Color.WHITE  # What the hour does to foam
var _sheets: Array[CPUParticles3D] = []
var _drop: StandardMaterial3D

func _ready() -> void:
	super()
	_drop = StandardMaterial3D.new()
	_drop.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drop.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for side: float in [-1.0, 1.0]:
		for turn in SPLASHES:
			var sheet := _sheet(side, turn)
			add_child(sheet)
			_sheets.append(sheet)

func _sheet(side: float, turn: int) -> CPUParticles3D:
	var sheet := CPUParticles3D.new()
	sheet.name = "Sheet%d_%d" % [int(side), turn]
	sheet.amount = DROPS
	sheet.lifetime = 1.15
	sheet.one_shot = true
	sheet.emitting = false
	sheet.explosiveness = 0.82
	sheet.local_coords = false
	sheet.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sheet.emission_box_extents = Vector3(0.12, 0.1, 0.9)
	sheet.spread = 20.0
	sheet.gravity = Vector3(0, -9.0, 0)
	sheet.angle_max = 360.0
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 0.8
	ball.radial_segments = 6
	ball.rings = 3
	sheet.mesh = ball
	sheet.scale_amount_min = 0.06
	sheet.scale_amount_max = 0.42
	var shrinks := Curve.new()
	shrinks.add_point(Vector2(0, 0.5))
	shrinks.add_point(Vector2(0.2, 1.0))
	shrinks.add_point(Vector2(1.0, 0.0))
	sheet.scale_amount_curve = shrinks
	sheet.material_override = _drop
	sheet.set_meta("side", side)
	return sheet

# force: 0 to 1
func throw_water(force: float) -> void:
	for sheet in _sheets:
		if sheet.emitting:
			continue
		var other: int = _sheets.find(sheet) % SPLASHES
		if other == 0 or not _sheets[_sheets.find(sheet) - 1].emitting:
			var side: float = sheet.get_meta("side")
			var at := Vector3(side * 0.7, 0.0, BOW + 0.2)
			var world := get_parent_node_3d().global_transform * at
			sheet.global_position = Vector3(world.x, sea.height(Vector2(world.x, world.z)) + 0.35, world.z)
			var way: float = get_parent_node_3d().velocity.length()
			sheet.direction = Vector3(side * 0.62, 1.0, -way * 0.17)
			sheet.initial_velocity_min = lerpf(2.2, 4.6, force)
			sheet.initial_velocity_max = lerpf(4.6, 9.5, force)
			sheet.restart()

func update(speed_share: float, delta: float) -> void:
	super(speed_share, delta)
	var foam := light * Color(0.86, 0.94, 1.0)
	_drop.albedo_color = Color(foam.r, foam.g, foam.b, 0.92)
	var barge := get_parent_node_3d()
	for arm in _bow_arms:
		var at := barge.global_transform * Vector3(arm.position.x, 0, arm.position.z)
		arm.position.y = _over(at) + LIFT
		var ahead := barge.global_transform * Vector3(arm.position.x, 0, arm.position.z - 0.8)
		arm.rotation.x = atan((_over(ahead) - _over(at)) / 0.8)
	_spray.position.y = 0.25 + _over(barge.global_transform * Vector3(0, 0, BOW))

func _over(at: Vector3) -> float:
	return sea.height(Vector2(at.x, at.z)) if weather.has("waves") else 0.0

func _draw_ribbon() -> void:
	_ribbon.clear_surfaces()
	var pieces := trail.ribbon()
	if pieces.size() < 2:
		return
	var heavier := sea.swell if weather.has("wake") else 0.0
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for piece in pieces:
		var middle: Vector3 = (piece.left + piece.right) * 0.5
		var fade := Color(1, 1, 1, piece.alpha * (1.0 + heavier * 1.6))
		for side: String in ["left", "right"]:
			var at: Vector3 = middle + (piece[side] - middle) * (1.0 + heavier * 0.5)
			at.y = _over(at) + LIFT
			_ribbon.surface_set_color(fade)
			_ribbon.surface_set_uv(Vector2(0.0 if side == "left" else 1.0, piece.life))
			_ribbon.surface_add_vertex(at)
	_ribbon.surface_end()
