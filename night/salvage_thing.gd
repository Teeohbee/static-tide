class_name SalvageThing
extends RefCounted
# Something on the bed, stamped from its parts onto a grid that weighs it. Metres, x along the bed and y up.

const PATH := "res://data/salvage.json"
const PER_METRE := 40
const COLUMNS := 240
const HALF := 120
const ROWS := 120
const EDGE_EVERY := 0.12

static var _records: Array = []

var name := ""
var treasure := ""  # Its id, if it's one of Treasures
var note := ""
var worth := 0
var buried := 0.0
var parts: Array = []
var outlines: Array[PackedVector2Array] = []  # One for each part
var mass := 0.0
var density := 0.0
var balance := Vector2.ZERO
var left := INF
var right := -INF
var tall := 0.0
var edge := PackedVector2Array()
var _grid := PackedFloat32Array()
var _drawn_on := Rect2i()
var _tops := PackedFloat32Array()

static func records() -> Array:
	if _records.is_empty():
		_records = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _records

static func named(thing_name: String, flip := false) -> SalvageThing:
	for record: Dictionary in records() + Treasures.all():
		if record.name == thing_name:
			return SalvageThing.new(record, flip)
	return null

func _init(record: Dictionary, flip := false) -> void:
	name = record.name
	treasure = record.get("id", "")
	note = record.note
	worth = int(record.get("worth", 0))
	buried = record.buried
	parts = record.parts
	_grid.resize(COLUMNS * ROWS)
	_tops.resize(COLUMNS)
	for part: Dictionary in parts:
		var shape := outline_of(part)
		if flip:
			shape = Transform2D.FLIP_X * shape
		outlines.append(shape)
		_stamp(shape, part.density)
	_weigh()
	_trace_edge()

static func outline_of(part: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	match part.shape:
		"box":
			var turned := Transform2D(part.get("turn", 0.0), Vector2(part.at[0], part.at[1]))
			var half := Vector2(part.size[0], part.size[1]) * 0.5
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				out.append(turned * (corner * half))
		"disc":
			for i in 40:
				out.append(Vector2(part.at[0], part.at[1]) + Vector2.from_angle(TAU * i / 40.0) * float(part.radius))
		"outline":
			for point: Array in part.points:
				out.append(Vector2(point[0], point[1]))
	return out

# Later parts replace what they cover
func _stamp(shape: PackedVector2Array, dense: float) -> void:
	var low := Vector2(INF, INF)
	var high := -low
	for point in shape:
		low = low.min(point)
		high = high.max(point)
	var from := Vector2i((low * PER_METRE).floor()) + Vector2i(HALF, 0)
	var to := Vector2i((high * PER_METRE).ceil()) + Vector2i(HALF + 1, 1)
	var box := Rect2i(from, to - from).intersection(Rect2i(0, 0, COLUMNS, ROWS))
	_drawn_on = box if _drawn_on.size == Vector2i.ZERO else _drawn_on.merge(box)
	for row in range(box.position.y, box.end.y):
		for column in range(box.position.x, box.end.x):
			if Geometry2D.is_point_in_polygon(_middle_of(column, row), shape):
				_grid[row * COLUMNS + column] = dense

static func _middle_of(column: int, row: int) -> Vector2:
	return Vector2(column - COLUMNS * 0.5 + 0.5, row + 0.5) / PER_METRE

func _weigh() -> void:
	var filled := 0
	for row in range(_drawn_on.position.y, _drawn_on.end.y):
		for column in range(_drawn_on.position.x, _drawn_on.end.x):
			var dense := _grid[row * COLUMNS + column]
			if dense <= 0.0:
				continue
			var at := _middle_of(column, row)
			filled += 1
			mass += dense
			balance += at * dense
			left = minf(left, at.x)
			right = maxf(right, at.x)
			_tops[column] = at.y
			tall = at.y + 0.5 / PER_METRE
	balance /= mass
	density = mass / filled

func _trace_edge() -> void:
	var x := left
	while x <= right + 0.01:
		var low := INF
		var high := 0.0
		for i in 60:
			if density_at(x, i * 0.05) > 0.0:
				low = minf(low, i * 0.05)
				high = i * 0.05
		if low < INF:
			edge.append(Vector2(x, low))
			edge.append(Vector2(x, high))
		x += EDGE_EVERY

func density_at(x: float, y: float) -> float:
	var column := floori(x * PER_METRE) + HALF
	var row := floori(y * PER_METRE)
	return _grid[row * COLUMNS + column] if column >= 0 and column < COLUMNS and row >= 0 and row < ROWS else 0.0

func top_at(x: float) -> float:
	return _tops[clampi(floori(x * PER_METRE) + HALF, 0, COLUMNS - 1)]
