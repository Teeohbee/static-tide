class_name WalkMap
extends RefCounted
# Where the fisher can walk: a floor made of rectangles (the quays, the jetty, a shop floor) with round and
# square things in the way (lamp posts, people, crates, a counter). No nodes, so tests can walk it.
# Rectangles may overlap; a body fits where its centre and the four points round its edge are all on the floor.

var floor_y := 0.0
var near_y := 0.0  # The walker's height, for maps with floors over floors
var areas: Array[Rect2] = []
var circles: Array = []  # [Vector2 centre, radius]
var blocks: Array[Rect2] = []

func _init(y := 0.0) -> void:
	floor_y = y

func add_area(r: Rect2) -> void:
	areas.append(r.abs())

func add_circle(c: Vector2, radius: float) -> void:
	circles.append([c, radius])

func add_block(r: Rect2) -> void:
	blocks.append(r.abs())

# What stands on the floor at this height
func circles_near(_y: float) -> Array:
	return circles

func on_floor(p: Vector2) -> bool:
	for r in areas:
		if r.has_point(p):
			return true
	return false

func floor_at(_p: Vector2) -> float:
	return floor_y

func can_stand(p: Vector2, radius := 0.3) -> bool:
	for q: Vector2 in [p, p + Vector2(radius, 0), p - Vector2(radius, 0), p + Vector2(0, radius), p - Vector2(0, radius)]:
		if not on_floor(q):
			return false
	for c: Array in circles:
		if p.distance_to(c[0]) < c[1] + radius:
			return false
	for b in blocks:
		if b.grow(radius).has_point(p):
			return false
	return true

# The step turned to run round the edge of whichever round thing it would end in, or p if that's blocked too
func _step_round(p: Vector2, step: Vector2, radius: float) -> Vector2:
	for c: Array in circles_near(near_y):
		if (p + step).distance_to(c[0]) < c[1] + radius:
			var to := p + step.slide((p - c[0]).normalized())
			if can_stand(to, radius):
				return to
	return p

# Moves from p by step, sliding round posts and along walls, which are tried an axis at a time
func slide(p: Vector2, step: Vector2, radius := 0.3) -> Vector2:
	var to := p + step
	if can_stand(to, radius):
		return to
	var beside := _step_round(p, step, radius)
	if beside != p:
		return beside
	var only_x := Vector2(to.x, p.y)
	if can_stand(only_x, radius):
		return only_x
	var only_y := Vector2(p.x, to.y)
	if can_stand(only_y, radius):
		return only_y
	return p

# Open air for the camera: on the floor or just over it, so a follow camera can be pulled in before it goes
# through a wall
func is_open(p: Vector2, margin := 0.4) -> bool:
	for r in areas:
		if r.grow(margin).has_point(p):
			return true
	return false
