class_name HaulDeck
extends Node
# The sonar's console, dials and lifting gear aboard the tug, and where the camera stands at them

# In the console's frame: over the fisher's shoulder, closer in with something hooked, and turned to the line
const EYES: Array[Vector3] = [Vector3(0.45, 2.15, 3.05), Vector3(0.80, 2.16, 2.42), Vector3(1.15, 2.05, 3.0)]
const AIMS: Array[Vector3] = [Vector3(0.82, 1.62, -1.0), Vector3(0.90, 1.70, -1.0), Vector3(2.05, 1.45, -1.0)]
const LEAN_TAKES := 0.7  # Seconds, about
const UNDER_WAY := 0.25  # What the console's lights are turned down to while she sails
const LAMP := 0.95
const RIDES := 0.95  # Share of what the swell does to the sonar's screen that the camera goes with

var screens: DeckScreens
var face: SonarFace
var machine := DeckMachine.new()
var full := FullSonar.new()
var barge: HaulTug
var look: NightLook
var _lean := 0.0
var _turn := 0.0

func _init(tug: HaulTug, night: NightLook) -> void:
	barge = tug
	barge.surface = night.surface
	look = night
	barge.machine = machine
	screens = DeckScreens.new(tug)
	face = screens.face

func _ready() -> void:
	barge.dress(GameState.upgrades)
	add_child(screens)
	machine.hull = barge.hull
	machine.rhoda = barge.rhoda
	machine.load_dial = screens.gauges[0]
	machine.intact_dial = screens.gauges[1]
	add_child(machine)
	add_child(full)
	full.show_these(face, screens.gauges)

func _process(_delta: float) -> void:
	var over := barge.hull.global_transform * (DeckKit.SPOT + DeckKit.LINE_OUT)
	machine.water.global_position = Vector3(over.x, barge.sea.height(Vector2(over.x, over.z)) + DeckWater.LIFT, over.z)

func power(is_on: bool) -> void:
	screens.power(is_on)

func fill_the_screen(is_full: bool) -> void:
	if is_full != full.visible:
		full.visible = is_full
		look.rest(is_full)

func light_up(at_work: float) -> void:
	var bright := lerpf(UNDER_WAY, 1.0, at_work)
	look.at_work = at_work
	look.work_lamp = DeckKit.light_on(barge.hull, barge.rhoda.on_the_arm(DeckKit.WORK_LAMP), DeckKit.WORK_LIGHT * bright)
	look.sonar_light = DeckKit.light_on(barge.hull, DeckKit.SCREEN_LIGHT, DeckKit.SCREEN_GLOWS * bright)
	look.console_lamp = DeckKit.light_on(barge.hull, DeckKit.lamp_at(), LAMP)

func ease_to(is_hooked: bool, at_the_line: bool, delta: float) -> void:
	var share := 1.0 - exp(-delta * 3.0 / LEAN_TAKES)
	_lean = lerpf(_lean, 1.0 if is_hooked else 0.0, share)
	_turn = lerpf(_turn, 1.0 if at_the_line else 0.0, share)

# How far the swell has moved the screen, in the frame of a tug on flat water. The horizon stays level whatever she does
func _carried() -> Vector3:
	var screen := DeckKit.console() * DeckKit.SCREEN_AT
	return Basis.from_euler(Vector3(barge.pitch, 0, barge.roll)) * screen - screen + Vector3(0, barge.heave, 0)

func camera_at() -> Transform3D:
	var steady := Transform3D(Basis(Vector3.UP, barge.heading), barge.position + Basis(Vector3.UP, barge.heading) * _carried() * RIDES) * DeckKit.console()
	var leaned := smoothstep(0.0, 1.0, _lean)
	var turned := smoothstep(0.0, 1.0, _turn)
	var eye := EYES[0].lerp(EYES[1], leaned).lerp(EYES[2], turned)
	var aim := AIMS[0].lerp(AIMS[1], leaned).lerp(AIMS[2], turned)
	return (steady * Transform3D(Basis.IDENTITY, eye)).looking_at(steady * aim)
