class_name HomeStroller
extends RefCounted
# Finds a way round Home on foot, and pushes a stick along it as a simulated player

const CELL := 0.25
const ROOM := 0.35
const NEXT_WITHIN := 0.35

var way := PackedVector3Array()

# Places to walk through from one spot to another, or nothing when there's no way
static func find(decks: HomeDecks, from: Vector3, to: Vector3) -> PackedVector3Array:
	var was := decks.near_y
	var start := _cell(from)
	var came := {start: start}
	var spots := {start: from}
	var edge: Array[Vector3i] = [start]
	var end := Vector3i.MAX
	while not edge.is_empty() and end == Vector3i.MAX:
		var here: Vector3i = edge.pop_front()
		for step: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			decks.near_y = spots[here].y
			var p := Vector2(spots[here].x, spots[here].z) + step.rotated(WardPlan.TURN_A) * CELL
			if not decks.can_stand(p, ROOM):
				continue
			var there := Vector3(p.x, decks.floor_at(p), p.y)
			var cell := _cell(there)
			if came.has(cell):
				continue
			came[cell] = here
			spots[cell] = there
			edge.append(cell)
			if there.distance_to(to) < CELL * 1.5:
				end = cell
				break
	decks.near_y = was
	var found := PackedVector3Array()
	while end != Vector3i.MAX and end != start:
		found.append(spots[end])
		end = came[end]
	found.reverse()
	return found

static func _cell(p: Vector3) -> Vector3i:
	var q := HomePlan.from_ward(Vector2(p.x, p.z)) / CELL
	return Vector3i(roundi(q.x), roundi(q.y), roundi(p.y))

# Which way to push from here, in the ward, or zero once there
func push(here: Vector3) -> Vector2:
	while not way.is_empty() and Vector2(way[0].x - here.x, way[0].z - here.z).length() < NEXT_WITHIN:
		way.remove_at(0)
	return Vector2.ZERO if way.is_empty() else Vector2(way[0].x - here.x, way[0].z - here.z).normalized()
