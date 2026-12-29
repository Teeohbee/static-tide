class_name Rhoda
extends Node3D
# The tug you haul with, the same at Home and at sea. dress() redraws her when something's bought.

signal redrawn

const STOWED := 1.7  # Height of the hook, hauled up out of the water
const FLICKERS := 0.12

var surface: Material
var _dressed_for := {}
var _pieces := {}
var _time := 0.0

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
	hang_the_line(STOWED, Basis.IDENTITY)
	set_process(_pieces.has("thrust_0"))
	redrawn.emit()

func part(part_name: String) -> Node3D:
	return _pieces[part_name]

func hang_the_line(height: float, leans: Basis) -> void:
	part("line").basis = leans * Basis.from_scale(Vector3(1.0, (DeckKit.HEAD.y - height) / DeckKit.LINE_LONG, 1.0))

func _process(delta: float) -> void:
	_time += delta
	for i in RhodaKit.DRIVES.size():
		part("thrust_%d" % i).scale = Vector3.ONE * (0.9 + FLICKERS * sin(_time * 9.0 + i))
