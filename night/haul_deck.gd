class_name HaulDeck
extends Node
# The sonar's console, dials and lifting gear aboard the tug, and where the camera stands at them

# In the console's frame: over the fisher's shoulder, closer in with something hooked, and turned to the line
const EYES: Array[Vector3] = [Vector3(0.45, 2.15, 3.05), Vector3(0.80, 2.16, 2.42), Vector3(1.15, 2.05, 3.0)]
const AIMS: Array[Vector3] = [Vector3(0.82, 1.62, -1.0), Vector3(0.90, 1.70, -1.0), Vector3(2.05, 1.45, -1.0)]
const LEAN_TAKES := 0.7  # Seconds, about
const UNDER_WAY := 0.25  # What the console's lights are turned down to while she sails
const LAMP := 0.95
const RIDES := 0.85  # Share of the swell the camera rides with the tug

var face := SonarFace.new()
var machine := DeckMachine.new()
var full := FullSonar.new()
var gauges: Array[GaugeFace] = []
var barge: HaulTug
var look: NightLook
var _views: Array[SubViewport] = []
var _lean := 0.0
var _turn := 0.0

func _init(tug: HaulTug, night: NightLook) -> void:
	barge = tug
	look = night
	barge.machine = machine

func _ready() -> void:
	var kit := DeckKit.new()
	kit.build()
	for piece: MeshInstance3D in kit.to_pieces(look.surface):
		barge.hull.add_child(piece)
	_mount(face, SonarFace.SIZE, DeckKit.SCREEN_AT, DeckKit.SCREEN)
	for i in 2:
		var gauge := GaugeFace.new()
		gauge.title = ["LOAD", "WORTH"][i]
		gauge.red = [Vector2(0.75, 1.0), Vector2(0.0, 0.3)][i]
		gauges.append(gauge)
		var glass := _mount(gauge, GaugeFace.SIZE, DeckKit.DIALS[i], Vector2.ONE * DeckKit.DIAL)
		for setting: Array in [[&"bow", 0.0], [&"lines", 0.0], [&"gain", 0.60], [&"is_round", true]]:
			glass.set_shader_parameter(setting[0], setting[1])
	machine.hull = barge.hull
	machine.load_dial = gauges[0]
	machine.worth_dial = gauges[1]
	add_child(machine)
	add_child(full)
	full.show_these(face, gauges)

func _mount(panel: Control, pixels: Vector2i, at: Vector3, size: Vector2) -> ShaderMaterial:
	var view := SubViewport.new()
	view.size = pixels
	view.disable_3d = true
	view.transparent_bg = true
	panel.size = pixels
	view.add_child(panel)
	add_child(view)
	_views.append(view)
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	glass.mesh = quad
	var shine := ShaderMaterial.new()
	shine.shader = preload("res://night/deck_screen.gdshader")
	shine.set_shader_parameter(&"screen_texture", view.get_texture())
	glass.material_override = shine
	glass.transform = DeckKit.console() * Transform3D(Basis.IDENTITY, at)
	barge.hull.add_child(glass)
	return shine

# The screen and dials are only drawn while somebody's at them, and go dark when they leave
func power(is_on: bool) -> void:
	if not is_on:
		face.haul = null
		face.queue_redraw()
	for view in _views:
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_on else SubViewport.UPDATE_ONCE
		view.process_mode = Node.PROCESS_MODE_INHERIT if is_on else Node.PROCESS_MODE_DISABLED

func fill_the_screen(is_full: bool) -> void:
	if is_full != full.visible:
		full.visible = is_full
		look.rest(is_full)

func light_up(at_work: float) -> void:
	var bright := lerpf(UNDER_WAY, 1.0, at_work)
	look.at_work = at_work
	look.work_lamp = DeckKit.light_on(barge.hull, DeckKit.WORK_LAMP, DeckKit.WORK_LIGHT * bright)
	look.sonar_light = DeckKit.light_on(barge.hull, DeckKit.SCREEN_LIGHT, DeckKit.SCREEN_GLOWS * bright)
	look.console_lamp = DeckKit.light_on(barge.hull, DeckKit.lamp_at(), LAMP)

func ease_to(is_hooked: bool, is_up: bool, delta: float) -> void:
	var share := 1.0 - exp(-delta * 3.0 / LEAN_TAKES)
	_lean = lerpf(_lean, 1.0 if is_hooked else 0.0, share)
	_turn = lerpf(_turn, 1.0 if is_up else 0.0, share)

func camera_at() -> Transform3D:
	var steady := Transform3D(Basis(Vector3.UP, barge.heading), barge.position + Vector3(0, barge.heave * RIDES, 0)) * DeckKit.console()
	var leaned := smoothstep(0.0, 1.0, _lean)
	var turned := smoothstep(0.0, 1.0, _turn)
	var eye := EYES[0].lerp(EYES[1], leaned).lerp(EYES[2], turned)
	var aim := AIMS[0].lerp(AIMS[1], leaned).lerp(AIMS[2], turned)
	return (steady * Transform3D(Basis.IDENTITY, eye)).looking_at(steady * aim)
