class_name Rhoda
extends Node3D
# The tug you haul with, the same at Home and at sea. dress() redraws her when something's bought.

signal redrawn

const STOWED := 1.7  # Height of the hook, hauled up out of the water
const STOWED_TURN := -0.95  # Radians the arm's swung in over the stern
const FLICKERS := 0.12

var surface: Material
var _dressed_for := {}
var _pieces := {}
var _time := 0.0
var _arm := Basis.IDENTITY
var _over := 0.0  # Radians the motors are turned

func _init(p_surface: Material) -> void:
	name = "Rhoda"
	surface = p_surface

func dress(levels: Dictionary) -> void:
	if not _pieces.is_empty() and levels == _dressed_for:
		return
	_dressed_for = levels.duplicate()
	for piece: Node3D in _pieces.values():
		piece.free()
	_pieces.clear()
	var kit := RhodaKit.new(levels)
	kit.build()
	for piece in kit.to_pieces(surface):
		_pieces[String(piece.name)] = piece
		add_child(piece)
	swing(0.0)
	hang_the_line(STOWED, Basis.IDENTITY)
	steer(_over)
	set_process(_pieces.has("thrust_0"))
	redrawn.emit()

func part(part_name: String) -> Node3D:
	return _pieces[part_name]

# 0 stowed to 1 out over the side
func swing(out: float) -> void:
	_arm = Basis(Vector3.UP, lerpf(STOWED_TURN, 0.0, smoothstep(0.0, 1.0, out)))
	part("arm").basis = _arm
	part("line").position = on_the_arm(DeckKit.HEAD + DeckKit.LINE_OUT)

# Where something on the arm has swung to, from where it is with the arm out
func on_the_arm(at: Vector3) -> Vector3:
	return DeckKit.ARM + _arm * (at - DeckKit.ARM)

func hang_the_line(height: float, leans: Basis) -> void:
	var line := part("line")
	line.basis = leans * Basis.from_scale(Vector3(1.0, (DeckKit.HEAD.y - height) / DeckKit.LINE_LONG, 1.0))
	part("hook").transform = Transform3D(leans, line.transform * Vector3(0, -DeckKit.LINE_LONG, 0))

func steer(over: float) -> void:
	_over = over
	for i in RhodaKit.DRIVES.size():
		if not _pieces.has("motor_%d" % i):
			continue
		part("motor_%d" % i).rotation.y = over
		if _pieces.has("thrust_%d" % i):
			part("thrust_%d" % i).rotation.y = over
			part("thrust_%d" % i).position = part("motor_%d" % i).transform * RhodaKit.THRUST

func tiller_grip() -> Transform3D:
	return part("motor_0").transform * Transform3D(Basis.IDENTITY, RhodaKit.TILLER_GRIP)

func _process(delta: float) -> void:
	_time += delta
	for i in RhodaKit.DRIVES.size():
		part("thrust_%d" % i).scale = Vector3.ONE * (0.9 + FLICKERS * sin(_time * 9.0 + i))
