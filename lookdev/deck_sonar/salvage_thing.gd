class_name SalvageThing
extends RefCounted
# Something on the bed, drawn from its parts onto a fine grid that gives its weight, balance, outline and echo.
# Metres, x along the bed and y up from it.

const PATH := "res://lookdev/deck_sonar/salvage.json"
const PER_METRE := 40
const COLUMNS := 240
const HALF := 120
const ROWS := 120
const EDGE_EVERY := 0.12

static var _records: Array = []

var name := ""
var note := ""
var worth := 0
var buried := 0.0
var flipped := false
var parts: Array = []
var mass := 0.0
var density := 0.0
var balance := Vector2.ZERO
var left := INF
var right := -INF
var edge := PackedVector2Array()
var _grid := PackedFloat32Array()
var _tops := PackedFloat32Array()

static func records() -> Array:
	if _records.is_empty():
		_records = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _records

static func named(thing_name: String, flip := false) -> SalvageThing:
	for record: Dictionary in records():
		if record.name == thing_name:
			return SalvageThing.new(record, flip)
	return null

func _init(record: Dictionary, flip := false) -> void:
	name = record.name
	note = record.note
	worth = int(record.worth)
	buried = record.buried
	parts = record.parts
	flipped = flip
	_grid.resize(COLUMNS * ROWS)
	_tops.resize(COLUMNS)
	for part: Dictionary in parts:
		_stamp(outline_of(part), part.density)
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
	for row in range(maxi(0, floori(low.y * PER_METRE)), mini(ROWS, ceili(high.y * PER_METRE) + 1)):
		for column in range(maxi(0, floori(low.x * PER_METRE) + HALF), mini(COLUMNS, ceili(high.x * PER_METRE) + HALF + 1)):
			if Geometry2D.is_point_in_polygon(_middle_of(column, row), shape):
				_grid[row * COLUMNS + (COLUMNS - 1 - column if flipped else column)] = dense

static func _middle_of(column: int, row: int) -> Vector2:
	return Vector2(column - COLUMNS * 0.5 + 0.5, row + 0.5) / PER_METRE

func _weigh() -> void:
	var filled := 0
	for row in ROWS:
		for column in COLUMNS:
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
