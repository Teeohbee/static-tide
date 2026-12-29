class_name Kiosk
extends Node3D
# Junk and Joy's kiosk on the roof: parcels, a screen to order on, and a drone waiting on the sign

const Role := WardPalette.Role
const EXACT := {"exact": true}
const COUNTER := 1.02

func _init() -> void:
	name = "Kiosk"
	position = RooftopPlan.KIOSK
	rotation.y = RooftopPlan.KIOSK_TURN
	var kit := WardKit.new(23)
	draw(kit)
	for piece in kit.to_pieces(WardLook.SURFACE):
		add_child(piece)

static func draw(b: WardKit) -> void:
	var wide := RooftopPlan.KIOSK_SIZE.x
	var deep := RooftopPlan.KIOSK_SIZE.y
	const HIGH := RooftopPlan.KIOSK_HIGH
	var back := -deep / 2.0
	b.box(Vector3(0, COUNTER / 2.0, -0.04), Vector3(wide - 0.08, COUNTER, deep - 0.12), "cloth1", Role.TANK, EXACT)
	b.box(Vector3(0, COUNTER + 0.03, 0), Vector3(wide, 0.06, deep), "wood2", Role.WOOD, EXACT)
	WardPeriod.stripes(b, Vector3(0, 0.62, deep / 2.0 - 0.1), wide - 0.1, 0.13, ["npink", "cloth4", "sheet2"])
	b.box(Vector3(0, (COUNTER + HIGH) / 2.0, back + 0.05), Vector3(wide - 0.1, HIGH - COUNTER - 0.06, 0.08), "cloth2", Role.TANK, EXACT)
	for side: float in [-1.0, 1.0]:
		b.box(Vector3(side * (wide / 2.0 - 0.05), (COUNTER + HIGH) / 2.0, -0.12), Vector3(0.09, HIGH - COUNTER - 0.06, deep - 0.26), "npink", Role.TANK, EXACT)
	b.box(Vector3(0, HIGH + 0.05, 0.08), Vector3(wide + 0.24, 0.1, deep + 0.14), "cloth1", Role.TANK, EXACT)
	b.box(Vector3(0, 1.72, back + 0.23), Vector3(wide - 0.2, 0.04, 0.28), "wood2", Role.WOOD, EXACT)
	for parcel: Array in [[-0.72, 0.3], [-0.36, 0.24], [0.02, 0.34], [0.44, 0.26], [0.76, 0.3]]:
		ParcelDrone.draw_parcel(b, Vector3(parcel[0], 1.74 + parcel[1] * 0.4, back + 0.25), parcel[1])
	for parcel: Array in [[0.32, 0.36], [0.74, 0.28]]:
		ParcelDrone.draw_parcel(b, Vector3(parcel[0], COUNTER + 0.06 + parcel[1] * 0.4, -0.05), parcel[1])
	WardPeriod.crt(b, Vector3(-0.5, COUNTER + 0.06, -0.1), 0.56, "cabin", "bars", "npink")
	b.glow(Vector3(0, HIGH - 0.25, 0.1), "ncream", 0.7, 0.05)
	_sign(b, HIGH + 0.1)

static func _sign(b: WardKit, foot: float) -> void:
	b.box(Vector3(0, foot + 0.53, 0.3), Vector3(2.1, 1.0, 0.07), "nboard", Role.TANK, EXACT)
	for x: float in [-0.8, 0.8]:
		b.box(Vector3(x, foot + 0.45, 0.22), Vector3(0.08, 0.9, 0.08), "wood2", Role.WOOD, EXACT)
	b.neon_text("JUNK", Vector3(-0.7, foot + 0.5, 0.38), 0.42, "npink", {"comes_on": 0.04})
	b.neon_text("AND JOY", Vector3(-0.83, foot + 0.12, 0.38), 0.27, "ncream", {"comes_on": 0.04})
	b.push(0.45, foot + 1.23, 0.3, 0.25)
	ParcelDrone.draw(b)
	b.pop()
