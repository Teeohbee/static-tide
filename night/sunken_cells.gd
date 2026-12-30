class_name SunkenCells
extends Node3D
# Builds the sunken city a cell at a time as she nears it, on a thread, so that a night starts no slower for it

const NEAR := 75.0  # Metres from her to a cell's middle: closer than this it has to be there
const AHEAD := 170.0
const BATCH := 8
const JUMP := 20.0  # Further than this in a frame and she was put there, by a tool or a test

var _map: NightMap
var _surface: Material
var _tug: Node3D
var _cells := {}  # Vector2i -> what draws each thing in it, until it's built
var _batch: Array[Vector2i] = []
var _made: Array[ArrayMesh] = []  # Never nodes: the thread may be stopped before they reach the tree
var _task := -1
var _is_leaving := false
var _was_at := Vector2.ZERO

func _init(map: NightMap, surface: Material, tug: Node3D) -> void:
	name = "SunkenCity"
	_map = map
	_surface = surface
	_tug = tug

func _ready() -> void:
	_cells = SunkenCity.cells(_map)
	_was_at = _at()
	add_child(SunkenCity.piece_of(SunkenCity.mesh_of([SunkenCity.seabed]), _surface, 0.0))
	_build_now(NEAR)

func _exit_tree() -> void:
	if _task >= 0:
		_is_leaving = true
		WorkerThreadPool.wait_for_task_completion(_task)
		_is_leaving = false
		_task = -1
		_made.clear()

func _process(_delta: float) -> void:
	var at := _at()
	var has_jumped := at.distance_to(_was_at) > JUMP
	_was_at = at
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		_collect()
	_build_now(AHEAD if has_jumped else NEAR)
	if _task < 0:
		_batch = _within(AHEAD).slice(0, BATCH)
		if not _batch.is_empty():
			_task = WorkerThreadPool.add_task(_pour_the_batch, false, "Sunken city")

func _at() -> Vector2:
	return Vector2(_tug.position.x, _tug.position.z)

# The cells not built yet, nearest first
func _within(reach: float) -> Array[Vector2i]:
	var at := _at()
	var found: Array[Vector2i] = []
	for cell: Vector2i in _cells:
		if SunkenCity.middle_of(cell).distance_to(at) < reach:
			found.append(cell)
	found.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return SunkenCity.middle_of(a).distance_to(at) < SunkenCity.middle_of(b).distance_to(at))
	return found

func _build_now(reach: float) -> void:
	if _within(reach).is_empty():
		return
	_collect()
	for cell in _within(reach):
		_put_in(cell, SunkenCity.mesh_of(_cells[cell]))

func _put_in(cell: Vector2i, mesh: ArrayMesh) -> void:
	var piece := SunkenCity.piece_of(mesh, _surface)
	piece.name = name_of(cell)
	add_child(piece)
	_cells.erase(cell)

static func name_of(cell: Vector2i) -> String:
	return "under_%d_%d" % [cell.x, cell.y]

func _pour_the_batch() -> void:
	for cell in _batch:
		if _is_leaving:
			return
		_made.append(SunkenCity.mesh_of(_cells[cell]))

func _collect() -> void:
	if _task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	for i in _batch.size():
		_put_in(_batch[i], _made[i])
	_made.clear()
