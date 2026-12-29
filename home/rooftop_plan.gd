class_name RooftopPlan
extends RefCounted
# Where everything is on Home's rooftop, in metres: the sea is +z, the city is -z

const DECK_Y := 1.3
const GARDEN_Y := 4.3
const SEABED_Y := -16.0
const DECK := Rect2(-11, -7, 22, 14)
const PARAPET := Vector2(0.3, 0.6)  # Thick, high
const GARDEN := Rect2(-10.2, -6.6, 8.4, 4.0)
const PENTHOUSE := Rect2(-10, -6.4, 8, 3.6)  # Under the garden
const LIFT_HOUSE := Rect2(5.2, -6.4, 4.8, 1.3)
const LIFT_HOUSE_HIGH := 2.9

const STAIR_TOP := Vector2(-1.7, -4.6)
const STAIR_FOOT := Vector2(2.7, -4.6)
const STAIR_WIDE := 2.0
const STAIR_STEPS := 11

const GAP := Vector2(2.4, 4.4)  # In the parapet, for the gangplank
const TUG := Vector3(1.4, 0, 9.0)
const TUG_HEADING := -PI / 2.0
const ABOARD := Vector3(3.4, 1.0, 8.0)  # Where the gangplank meets her
const GANGPLANK := Vector3(3.4, DECK_Y, 6.4)
const STARTS_AT := Vector3(2.9, DECK_Y, 5.7)
const FACING_IN := 0.85

# At the middle of each counter's front, customers on +z
const RUIS_BAR := Vector3(-6, DECK_Y, -0.4)
const RUIS_WIDE := 6.0
const RUIS_POTS: Array[Vector3] = [RUIS_BAR + Vector3(-0.95, 0.92, -1.75), RUIS_BAR + Vector3(0.95, 0.92, -1.75)]
const HEXS_BAR := Vector3(7.6, DECK_Y, -2.6)
const HEXS_WIDE := 4.6
const BAR_DEEP := 2.4
const STOOLS := 4

const PEOPLE := {  # id: [where, turn]
	"rui": [Vector3(-6, DECK_Y, -1.3), PI],
	"hex": [Vector3(7.6, DECK_Y, -3.5), PI],
	"courier": [Vector3(4.9, DECK_Y, 0.6), 2.4],
	"bo": [Vector3(6.6, DECK_Y, 4.6), 0.0],
	"yuki": [Vector3(-4.6, GARDEN_Y, -3.4), PI],
	"watcher": [Vector3(-8.4, GARDEN_Y, -3.2), PI],
}
const BODY := 0.4

const KEEPSAKES := {  # Treasure: [where, turn, how much floor it takes]
	"soup_pot": [RUIS_BAR + Vector3(1.85, 1.1, -0.18), 0.3, 0.0],
	"arcade_cabinet": [Vector3(10.3, DECK_Y, -2.7), 0.0, 0.42],
	"delivery_bike": [Vector3(5.9, DECK_Y, 0.25), 0.5, 0.45],
	"accordion": [Vector3(7.5, DECK_Y, 4.75), PI - 0.25, 0.32],
	"stone_lantern": [Vector3(-3.6, GARDEN_Y, -3.05), 0.0, 0.3],
	"star_globe": [Vector3(-7.45, GARDEN_Y, -3.0), 0.0, 0.26],
}

const SIGNS := {  # Treasure: [its middle, turn, where the camera sees it light, from its middle]
	"neon_moon": [Vector3(-6.6, GARDEN_Y + 3.1, -6.5), 0.0, Vector3(1.2, -1.2, 4.6)],
	"neon_cat": [Vector3(-8.2, DECK_Y + 2.96 + 1.02, 0.6), 0.0, Vector3(0.9, -0.5, 3.6)],
	"neon_peach": [Vector3(10.75, DECK_Y + 0.6 + 1.75, 4.6), -PI / 2.0, Vector3(-0.8, -0.2, 3.6)],
	"neon_swallow": [Vector3(7.6, DECK_Y + LIFT_HOUSE_HIGH + 2.75, -4.05), 0.0, Vector3(-1.2, -1.3, 4.6)],
	"neon_bath": [Vector3(-10.8, DECK_Y + 0.6 + 1.35, 3.6), PI / 2.0, Vector3(-0.8, -0.1, 3.4)],
	"open_sign": [RUIS_BAR + Vector3(2.1, 2.2, 1.55), 0.0, Vector3(-1.9, -0.35, 2.3)],
}

const POSTS: Array[Vector2] = [Vector2(-3.6, 1.6), Vector2(3.8, 1.2), Vector2(3.8, 4.9), Vector2(-3.8, 5.2), Vector2(-10.6, 6.4), Vector2(10.6, 6.4)]
const TABLES: Array[Vector2] = [Vector2(0.6, 3.9), Vector2(-7.4, 4.6)]
const SOFAS: Array[Rect2] = [Rect2(-1.42, 1.4, 2.42, 0.95), Rect2(-3.2, 2.5, 0.95, 2.4)]
const BEDS: Array[Rect2] = [Rect2(5.4, 5.4, 4.8, 0.9), Rect2(-10.4, 2.0, 0.9, 4.0)]
const GARDEN_SOFA := Rect2(-4.8, -6.4, 2.4, 0.95)
const GARDEN_BEDS: Array[Rect2] = [Rect2(-9.8, -6.4, 0.9, 3.4), Rect2(-8.4, -6.4, 3.4, 0.8)]
const TELESCOPE := Vector2(-6.4, -3.3)

const CANVAS_Y := 4.9
const CANVAS := Rect2(-3.85, 1.2, 7.9, 4.0)
const BOARDS := Rect2(-4.2, 0.9, 8.4, 4.6)
const JUKEBOX := Rect2(-2.85, -2.8, 0.86, 0.45)

const KIOSK := Vector3(-5.2, DECK_Y, 6.15)  # Opposite Rui's, its customers on -z
const KIOSK_TURN := PI
const KIOSK_SIZE := Vector2(2.1, 1.0)  # Wide, deep
const KIOSK_HIGH := 2.35
const KIOSK_FRONT := Vector3(-5.2, DECK_Y, 5.0)

const ORDERS := {  # Upgrade: [where the drone leaves it, where the camera sees that from], in the tug's frame
	"lanterns": [Vector3(0.42, 2.64, 0.88), Vector3(3.6, 0.7, 1.6)],
	"planters": [Vector3(0.95, 1.95, 1.5), Vector3(3.2, 1.3, 1.6)],
	"deck_chair": [Vector3(0.4, 2.2, -0.2), Vector3(3.4, 1.4, -2.2)],
	"koi_sign": [Vector3(-0.45, 2.2, 1.5), Vector3(-2.3, 1.1, -2.0)],
	"radio": [Vector3(-0.5, 1.4, 2.13), Vector3(-1.7, 0.8, 1.2)],
	"wind_chimes": [Vector3(-0.06, 2.5, 0.3), Vector3(-1.5, 0.25, -0.5)],
	"hammock": [Vector3(-0.45, 2.5, 0.2), Vector3(-3.0, 1.2, -1.2)],
}

const NEIGHBOURS: Array[AABB] = [AABB(Vector3(-29, SEABED_Y, -20), Vector3(14, 35.5, 13)), AABB(Vector3(15.5, SEABED_Y, -21), Vector3(12, 26.5, 11))]

static func stools(bar: Vector3, wide: float) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for i in STOOLS:
		found.append(Vector2(bar.x - wide / 2.0 + 0.6 + i * (wide - 1.2) / (STOOLS - 1), bar.z + 0.75))
	return found

static func table_stools(at: Vector2) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for i in 3:
		found.append(at + Vector2(cos(i * 2.1), sin(i * 2.1)) * 0.95)
	return found

static func bar_rect(bar: Vector3, wide: float) -> Rect2:
	return Rect2(bar.x - wide / 2.0, bar.z - BAR_DEEP, wide, BAR_DEEP + 0.2)

static func kiosk_rect() -> Rect2:
	return Rect2(Vector2(KIOSK.x, KIOSK.z) - KIOSK_SIZE / 2.0, KIOSK_SIZE)

static func stair_y(p: Vector2) -> float:
	return lerpf(GARDEN_Y, DECK_Y, clampf(inverse_lerp(STAIR_TOP.x, STAIR_FOOT.x, p.x), 0.0, 1.0))

static func stair_rect() -> Rect2:
	return Rect2(STAIR_TOP.x - 0.2, STAIR_TOP.y - STAIR_WIDE / 2.0, STAIR_FOOT.x - STAIR_TOP.x + 0.2, STAIR_WIDE)

# What the camera can't be in or see through
static func solids() -> Array[AABB]:
	var found: Array[AABB] = [
		AABB(Vector3(DECK.position.x, SEABED_Y, DECK.position.y), Vector3(DECK.size.x, DECK_Y - SEABED_Y, DECK.size.y)),
		_box(PENTHOUSE, DECK_Y, GARDEN_Y), _box(GARDEN, GARDEN_Y - 0.2, GARDEN_Y),
		_box(LIFT_HOUSE, DECK_Y, DECK_Y + LIFT_HOUSE_HIGH + 2.6),
		_box(CANVAS, CANVAS_Y - 0.2, CANVAS_Y + 0.2),
		_box(kiosk_rect(), DECK_Y, DECK_Y + KIOSK_HIGH),
		_box(Rect2(-7.2, 1.05, 2.4, 0.15), DECK_Y + 2.2, DECK_Y + 2.74),
	]
	for bar: Array in [[RUIS_BAR, RUIS_WIDE], [HEXS_BAR, HEXS_WIDE]]:
		var r := bar_rect(bar[0], bar[1])
		found.append(_box(Rect2(r.position, Vector2(r.size.x, 0.2)), DECK_Y, DECK_Y + 2.7))
		found.append(_box(Rect2(r.position, Vector2(0.2, BAR_DEEP - 0.2)), DECK_Y, DECK_Y + 2.7))
		found.append(_box(Rect2(r.end.x - 0.2, r.position.y, 0.2, BAR_DEEP - 0.2), DECK_Y, DECK_Y + 2.7))
		found.append(_box(Rect2(r.position.x, r.end.y - 0.7, r.size.x, 0.7), DECK_Y, DECK_Y + 1.1))
		found.append(_box(Rect2(r.position.x - 0.3, bar[0].z - 2.5, r.size.x + 0.6, 4.2), DECK_Y + 2.7, DECK_Y + 3.0))
	for i in STAIR_STEPS:
		var x := lerpf(STAIR_TOP.x, STAIR_FOOT.x, (i + 0.5) / STAIR_STEPS)
		var tread := (STAIR_FOOT.x - STAIR_TOP.x) / STAIR_STEPS
		found.append(_box(Rect2(x - tread / 2.0, stair_rect().position.y, tread, STAIR_WIDE), DECK_Y, stair_y(Vector2(x, 0))))
	found.append_array(NEIGHBOURS)
	return found


static func _box(r: Rect2, from: float, to: float) -> AABB:
	return AABB(Vector3(r.position.x, from, r.position.y), Vector3(r.size.x, to - from, r.size.y))
