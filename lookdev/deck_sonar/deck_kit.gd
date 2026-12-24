class_name DeckKit
extends WardKit
# The tug with her working deck cleared for the sonar, its console, lamp and davit. The hull's frame: bow to -z, starboard +x.

const CONSOLE_AT := Vector3(0.35, 0.0, 3.0)
const TURNED := -0.64  # The screen faces aft and to port
# In the console's own frame, the screen facing +z
const SCREEN_AT := Vector3(0, 1.98, 0.345)
const SCREEN := Vector2(1.16, 0.87)
const LAMP := Vector3(1.02, 2.22, 0.3)
# In the hull's frame
const SPOT := Vector3(3.27, 0, 3.94)  # Where the line goes in
const HEAD := Vector3(3.27, 2.75, 3.94)
const WORK_LAMP := Vector3(2.9, 2.35, 3.9)  # The shaders in lookdev/night hold this too, in the world's frame

func _init() -> void:
	super(77)
	on_the_boat = true

static func console() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, TURNED), CONSOLE_AT)

static func lamp_at() -> Vector3:
	return console() * LAMP

func build() -> void:
	push(0, 0, 0, PI / 2.0)
	begin_part("tug")
	WardTug._hull(self)
	WardTug._deck(self)
	WardTug._tyres(self)
	WardTug._wheelhouse(self)
	end_part()
	pop()
	begin_part("deck")
	_canopy()
	_davit()
	push(CONSOLE_AT.x, 0, CONSOLE_AT.z, TURNED)
	_cabinet()
	_monitor()
	_hanging_lamp()
	pop()
	end_part()

func _canopy() -> void:
	for x: float in [-1.1, 1.15]:
		pillar(Vector3(x, 0.6, 2.25), 0.04, 0.04, 2.15, "wood2", Role.WOOD)
	pillar(Vector3(1.15, 0.6, 3.75), 0.04, 0.04, 2.0, "wood2", Role.WOOD)
	for i in 5:
		box(Vector3(0.02, 2.74 - i * 0.035, 2.2 + i * 0.4), Vector3(2.6, 0.05, 0.42), ["rust", "sheet2"][i % 2], Role.SHEET, {"exact": true, "turn_x": 0.09})

func _cabinet() -> void:
	box(Vector3(0, 1.0, -0.05), Vector3(1.5, 0.86, 0.7), "wood", Role.WOOD, EXACT)
	box(Vector3(0, 1.46, 0.08), Vector3(1.6, 0.07, 1.05), "wood2", Role.WOOD, EXACT)
	box(Vector3(-0.2, 1.525, 0.45), Vector3(0.62, 0.06, 0.2), "cloth1", Role.TANK, EXACT)
	for i in 3:
		box(Vector3(0, 1.3 - i * 0.12, 0.31), Vector3(1.5, 0.12, 0.03), ["sheet3", "sheet2", "cloth2"][i], Role.SHEET, EXACT)

func _monitor() -> void:
	box(Vector3(0.07, SCREEN_AT.y, 0.02), Vector3(1.54, 0.99, 0.6), "cloth1", Role.TANK, EXACT)
	box(Vector3(0, SCREEN_AT.y, 0.32), Vector3(1.24, 0.94, 0.04), "nboard", Role.TANK, EXACT)
	for i in 3:
		var knob := Vector3(0.735, SCREEN_AT.y + 0.24 - i * 0.2, 0.32)
		tube(knob, knob + Vector3(0, 0, 0.05), 0.05, 0.05, "sheet2", Role.TANK, {"sides": 8, "exact": true})

func _hanging_lamp() -> void:
	tube(LAMP + Vector3(0, 0.4, 0), LAMP + Vector3(0, 0.12, 0), 0.015, 0.015, "cable", Role.CABLE)
	pillar(LAMP + Vector3(0, 0.05, 0), 0.15, 0.05, 0.09, "sheet1", Role.METAL, {"sides": 10})
	lamp(LAMP, 0.07)

func _davit() -> void:
	tube(Vector3(1.25, 0.7, 3.95), Vector3(1.55, 2.45, 3.95), 0.07, 0.06, "sheet3", Role.METAL)
	tube(Vector3(1.55, 2.45, 3.95), HEAD, 0.06, 0.045, "sheet3", Role.METAL)
	tube(HEAD - Vector3(0, 0.02, 0.05), HEAD + Vector3(0, -0.02, 0.05), 0.1, 0.1, "steel", Role.METAL, {"sides": 9})
	tube(HEAD, SPOT - Vector3(0, 0.3, 0), 0.013, 0.013, "cloth1", Role.CABLE, EXACT)
	lamp(WORK_LAMP, 0.08)
