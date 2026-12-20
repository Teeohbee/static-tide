extends Node3D

const SHOTS := preload("res://lookdev/n64/arcade_shots.gd")
const ENVIRONMENT := preload("res://lookdev/n64/n64_environment.tres")

func _ready() -> void:
	var builder := WardBuilder.new(self)
	builder._build_water()
	_build_quays(builder)
	var district := OuterWard.new(builder)
	district._build_washline()
	district._build_arcade()
	builder._build_spot_markers()
	builder.kit.commit(self)

	var barge := Barge.new()
	barge.position = Vector3(-19, 0, 40)
	barge.heading = PI
	add_child(barge)
	barge.drive(Vector2.ZERO, 0.0)

	var outdoor := ENVIRONMENT.duplicate() as Environment
	outdoor.fog_depth_begin = 16.0
	outdoor.fog_depth_end = 64.0
	for view: String in SHOTS.VIEWS:
		var camera := Camera3D.new()
		camera.name = view
		camera.environment = ENVIRONMENT if view == "Wall" else outdoor
		add_child(camera)
		SHOTS.frame(camera, view)


func _build_quays(builder: WardBuilder) -> void:
	var height := WardBuilder.QUAY_HEIGHT
	for strip: Array in OuterWard.quay_strips():
		var corner: Vector3 = strip[0]
		if corner.z < WardBuilder.FRONT:
			continue
		var size: Vector3 = strip[1]
		var centre := corner + Vector3(size.x * 0.5, (height - 3.0) * 0.5, size.z * 0.5)
		builder.box(self, Vector3(size.x, height + 3.0, size.z), centre, builder.kit.pavers)

	for edge: Array in OuterWard.edges(height):
		var start: Vector3 = edge[0]
		if start.z < 0.0:
			continue
		var end: Vector3 = edge[1]
		var inward: Vector3 = -edge[2]
		builder.kit.kerb_line(start + inward * 0.2, end + inward * 0.2)
		builder.kit.railing(start + inward * 0.35, end + inward * 0.35)
