class_name CreditsRoll
extends Control
# The credits after the ending: the game, who made it and what it's made with, rising slowly up the screen

const SECONDS := 40.0
const SKIP_AFTER := 0.3
const ENTRIES := [
	["title", "STATIC TIDE"],
	["sub", "塩光区  //  SALTLIGHT WARD"],
	["gap", ""],
	["head", "MADE BY"],
	["name", "Toby Clarke"],
	["gap", ""],
	["head", "TYPE"],
	["name", "Dela Gothic One, by the Dela Gothic One Project Authors"],
	["name", "Rajdhani, by Indian Type Foundry"],
	["name", "Share Tech Mono, by Carrois Apostrophe"],
	["small", "Under the SIL Open Font License 1.1"],
	["gap", ""],
	["head", "MODELS AND GLYPHS"],
	["name", "City Kit Commercial, City Kit Industrial, Retro Urban Kit, Watercraft Kit and Input Prompts, by Kenney"],
	["small", "CC0 1.0, kenney.nl"],
	["gap", ""],
	["head", "MADE WITH"],
	["name", "Godot Engine"],
	["small", "MIT licence, godotengine.org"],
	["gap", ""],
	["gap", ""],
	["sub", "For Mei, who rang the bell."],
]

var column: VBoxContainer
var elapsed := 0.0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	for entry: Array in ENTRIES:
		column.add_child(_label(entry[0], entry[1]))
	visible = false

func _label(kind: String, caption: String) -> Control:
	var label: Label
	match kind:
		"title":
			label = UiKit.display(caption, 72, UiKit.BONE)
		"sub":
			label = UiKit.mono(caption, 24, UiKit.AMBER)
		"head":
			label = UiKit.mono(caption, 20, UiKit.TEAL)
		"small":
			label = UiKit.mono(caption, 18, UiKit.DIM)
		"gap":
			label = UiKit.label("", 40, UiKit.BONE)
		_:
			label = UiKit.label(caption, 28, UiKit.BONE, UiKit.BODY_FONT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return UiKit.outline(label, 4)

func start() -> void:
	elapsed = 0.0
	visible = true
	_place()

func advance(delta: float) -> void:
	elapsed += delta
	_place()

func is_over() -> bool:
	return elapsed >= SECONDS

func text() -> String:
	return "\n".join(ENTRIES.map(func(e: Array) -> String: return e[1]))

# From just below the screen to just above it over SECONDS
func _place() -> void:
	column.size.x = minf(size.x * 0.7, 1100.0)
	column.position.x = (size.x - column.size.x) / 2.0
	var height := column.get_combined_minimum_size().y
	column.position.y = lerpf(size.y, -height, clampf(elapsed / SECONDS, 0.0, 1.0))

# The drift: high and slow along the canal and back toward the shrine
static func camera_at(t: float) -> Transform3D:
	var s := clampf(t / SECONDS, 0.0, 1.0)
	var eye := Vector3(lerpf(-40.0, 30.0, s), 9.0 + sin(t * 0.2) * 0.6, 14.0)
	var look := Vector3(eye.x - 8.0, 2.0, -6.0)
	return Transform3D(Basis.looking_at(look - eye), eye)
