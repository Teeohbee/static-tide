extends Node3D
# Throwaway: a rough Home to walk and sail round. After `--`: --stills=<folder> or --play, and --layout=<n>

enum Stage { ASHORE, TALKING, BOARDING, AFLOAT, DOCKING }

const LIGHTS := [["Dusk", 19.15], ["Night", 22.0], ["Morning", 8.0], ["Day", 13.0]]
const GONE: Array[String] = ["TowerA", "TowerB", "TowerC", "MainBridge", "HighBridge", "GalleryA", "GalleryB", "Lines", "WashingLine", "Landing",
	"LandingStair", "Skiff", "LookoutRail", "Signs", "Doorsteps", "Lookout", "TowerANorth", "TowerABack", "TowerBNorth", "TowerBBack", "TowerCWest",
	"TowerCEast", "TowerCBack", "TurbineMast", "Booms"]
const STAND_IN := {
	"rui": "Stand-in line. I'm at this bar day and night now.",
	"hex": "Stand-in line. Workshop's here, right by your boat.",
	"courier": "Stand-in line. I pass through this corner.",
	"bo": "Stand-in line. I look after these planters.",
	"yuki": "Stand-in line. You can see your boat from up here.",
	"watcher": "Stand-in line. I keep an eye on the canal.",
}
const NAMES := {"rui": "Rui", "hex": "Hex", "courier": "Pell", "bo": "Old Bo", "yuki": "Yuki", "watcher": "Ines"}
const TALK_REACH := 2.6
const BOARD_REACH := 1.6
const MOOR_REACH := 6.5
const SLOW := 3.0
const PLANK_SECONDS := 0.9
const GLIDE_SECONDS := 1.8

var plan: HomePlan
var decks: HomeDecks
var water: HomeWater
var look := WardLook.new()
var barge := Barge.new()
var walker := Walker.new()
var rig: HomeCamera
var stage := Stage.ASHORE
var which := 0
var light := 0
var frames: HomeFrames
var talked_to := {}
var settings: GameSettings
var _ward_set: WardSet
var _built: Array[Node] = []
var _camera := Camera3D.new()
var _gangplank := MeshInstance3D.new()
var _picker := TargetPicker.new()
var _marker := TargetMarker.new()
var _dialogue := DialogueBox.new()
var _prompts := PromptBar.new()
var _label := UiKit.outline(UiKit.label("", 26))
var _label_left := 0.0
var _seconds := 0.0
var _from := Vector3.ZERO
var _from_heading := 0.0
var _to_heading := 0.0
var _act_was_down := false
var _frame_began := 0

func _ready() -> void:
	settings = GameSettings.load_from(GameSettings.DEFAULT_PATH)
	InputRemap.apply(settings.bindings)
	Haptics.strength = settings.rumble
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	add_child(look)
	look.light_touch = GameSettings.uses_deck_preset(settings.quality, GameSettings.on_a_deck_screen())
	_add_the_ward()
	add_child(barge)
	barge.go_to_helm()
	add_child(walker)
	walker.brisk = settings.brisk_walk
	_gangplank.mesh = BoxMesh.new()
	_gangplank.material_override = PartKit.flat_material(Color(0.24, 0.16, 0.1), 0.85)
	add_child(_gangplank)
	_camera.fov = Ward.FOV
	_camera.near = 0.2
	_camera.far = 1600.0
	add_child(_camera)
	look.follow(_camera)
	look.tug = barge.hull
	look.movers.assign([barge.hull, walker])
	_add_the_ui()
	lay_out(0)
	var painter := WardPainter.new(look)
	add_child(painter)
	painter.paint_all(self)
	add_child(_marker)
	set_light(0)
	frames = HomeFrames.new()
	var pilot := HomePilot.asked_for(self)
	if pilot != null:
		add_child(pilot)

# The city, the crane and the marks stay. What Home replaces goes.
func _add_the_ward() -> void:
	_ward_set = (load("res://world_v2/ward_set.tscn") as PackedScene).instantiate()
	add_child(_ward_set)
	_ward_set.hand_over_the_tug()
	for part in GONE:
		_ward_set.get_node(part).free()
	for part: String in ["Turbine", "Fan"]:
		(_ward_set.get_node(part) as Node3D).visible = false
		_ward_set.get_node(part).remove_from_group(WardLook.LAMP_GROUP)
	var markers := SpotMarkers.new()
	add_child(markers)
	markers.build()

func _add_the_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(_dialogue)
	_dialogue.finished.connect(func() -> void:
		stage = Stage.ASHORE)
	_prompts.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompts.position.y -= 46
	layer.add_child(_prompts)
	_label.position = Vector2(40, 32)
	layer.add_child(_label)

# --- Layouts ---

func lay_out(layout: int) -> void:
	which = layout
	plan = HomePlan.new(which)
	decks = HomeDecks.new(plan)
	water = HomeWater.new(plan)
	for node in _built:
		node.free()
	_built.clear()
	var kit := HomeKit.new(plan)
	kit.build()
	for piece in kit.to_pieces(WardLook.SURFACE):
		add_child(piece)
		_built.append(piece)
	for id: String in HomePlan.PEOPLE:
		var figure := HarbourCast.play(id)
		figure.name = id.capitalize()
		figure.position = plan.stands_at(id)
		figure.rotation.y = HomePlan.facing(HomePlan.PEOPLE[id].faces)
		add_child(figure)
		_built.append(figure)
	barge.hull_shape = HomeHull.new(water)
	rig = HomeCamera.new(_camera, barge, walker, water)
	look.lamps_moved()
	tie_up(HomePlan.facing(HomePlan.EAST))
	step_ashore()
	say("Layout %d of %d: %s" % [which + 1, HomePlan.LAYOUTS.size(), plan.layout.name])

func set_light(to: int) -> void:
	light = to
	look.hour = LIGHTS[light][1]

func say(words: String) -> void:
	_label.text = words
	_label_left = 4.0

# --- The mooring ---

func moored_at() -> Vector3:
	return HomePlan.at(HomePlan.MOORED, 0.0)

func tie_up(heading: float) -> void:
	barge.position = moored_at()
	barge.heading = heading
	barge.velocity = Vector3.ZERO
	barge.can_move = false
	var top := _plank_top()
	var foot := _plank_foot()
	(_gangplank.mesh as BoxMesh).size = Vector3(0.75, 0.06, top.distance_to(foot) + 0.3)
	_gangplank.global_transform = Transform3D(Basis.looking_at(foot - top), (top + foot) / 2.0)
	_gangplank.visible = true

func _plank_top() -> Vector3:
	return HomePlan.at(HomePlan.MOORED - Vector2(0, 1.3), 1.0)

func _plank_foot() -> Vector3:
	return HomePlan.at(HomePlan.STEP, HomePlan.DECK_Y + 0.03)

func step_ashore() -> void:
	stage = Stage.ASHORE
	barge.fisher.visible = false
	walker.visible = true
	walker.place(decks, HomePlan.at(HomePlan.STEP, HomePlan.DECK_Y), HomePlan.facing(HomePlan.NORTH))
	rig.yaw = rig.clear_yaw(walker.heading)
	rig.snap(CameraRig.Shot.WALK)

func _cast_off() -> void:
	stage = Stage.AFLOAT
	walker.visible = false
	_gangplank.visible = false
	barge.fisher.visible = true
	barge.can_move = true
	rig.snap(CameraRig.Shot.SAIL)

func can_moor() -> bool:
	return barge.position.distance_to(moored_at()) < MOOR_REACH and barge.velocity.length() < SLOW

# --- Each frame ---

func _process(delta: float) -> void:
	_time_the_frame()
	var act := Input.is_action_pressed("act")
	var input := WardInput.for_frame(act, _act_was_down)
	_act_was_down = act
	_seconds += delta
	match stage:
		Stage.ASHORE:
			_walk(input, delta)
		Stage.TALKING:
			_prompts.set_prompts([["A", "Go on"]])
			if input.act_pressed:
				_dialogue.advance()
		Stage.BOARDING:
			_walk_the_plank(_seconds / PLANK_SECONDS)
		Stage.AFLOAT:
			_sail(input, delta)
		Stage.DOCKING:
			_glide(_seconds / GLIDE_SECONDS)
	_look_about(input, delta)
	_marker.advance(delta)
	animate_the_ward()
	_label_left -= delta
	_label.modulate.a = clampf(_label_left, 0.0, 1.0)
	_switches(input)

func animate_the_ward() -> void:
	_ward_set.animate(look.time)

func _time_the_frame() -> void:
	var now := Time.get_ticks_usec()
	if _frame_began > 0:
		frames.add("%s, layout %d" % ["afloat" if stage in [Stage.AFLOAT, Stage.DOCKING] else "ashore", which + 1], (now - _frame_began) / 1000.0)
	_frame_began = now

func _exit_tree() -> void:
	if frames != null:
		frames.save()

func _switches(input: WardInput) -> void:
	if input.just_pressed("pause"):
		get_tree().quit()
	elif input.just_pressed("next_target"):
		set_light((light + 1) % LIGHTS.size())
		say(LIGHTS[light][0])
	elif input.just_pressed("rest") and stage in [Stage.ASHORE, Stage.AFLOAT]:
		lay_out((which + 1) % HomePlan.LAYOUTS.size())

func _look_about(input: WardInput, delta: float) -> void:
	var push := input.look()
	if settings.invert_y:
		push.y = -push.y
	var shot := CameraRig.Shot.WALK
	if stage == Stage.TALKING:
		shot = CameraRig.Shot.TALK
	elif stage in [Stage.AFLOAT, Stage.DOCKING]:
		shot = CameraRig.Shot.SAIL
	rig.look(push, shot, delta)
	rig.update(delta, shot)

func _walk(input: WardInput, delta: float) -> void:
	walker.jogging = Input.is_action_pressed("reel")
	walker.walk(input.stick().rotated(-rig.yaw), delta)
	var target := _picker.choose(walker.position, walker.heading, _offers())
	var says: Array = [["RT", "Jog"], ["X", "Layout"], ["LB", "Light"]]
	if target.is_empty():
		_marker.put_out()
	else:
		_marker.point_at(target.at, target.get("tall", TargetMarker.ABOVE_HEAD))
		says.push_front(["A", target.text])
	_prompts.set_prompts(says)
	if input.act_pressed and not target.is_empty():
		(target.do as Callable).call()

func _offers() -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	for id: String in HomePlan.PEOPLE:
		var stands := plan.stands_at(id)
		if absf(stands.y - walker.position.y) < HomeDecks.STOREY:
			offers.append({"id": id, "text": "Talk to " + NAMES[id], "from": stands, "reach": TALK_REACH, "at": stands, "do": talk_to.bind(id)})
	var step := HomePlan.at(HomePlan.STEP, HomePlan.DECK_Y)
	if absf(step.y - walker.position.y) < HomeDecks.STEP_UP:
		offers.append({"id": "boat", "text": "Board", "from": step, "reach": BOARD_REACH, "at": _plank_top(), "tall": 0.9, "do": _board})
	return offers

func talk_to(id: String) -> void:
	stage = Stage.TALKING
	talked_to[id] = true
	var to := plan.stands_at(id) - walker.position
	walker.velocity = Vector3.ZERO
	walker.heading = atan2(-to.x, -to.z)
	rig.talk_focus = plan.stands_at(id)
	_marker.put_out()
	_dialogue.play([{"who": NAMES[id], "text": STAND_IN[id]}])

func _board() -> void:
	stage = Stage.BOARDING
	_seconds = 0.0
	_marker.put_out()
	Audio.play_cue("ui_select")

func _walk_the_plank(t: float) -> void:
	_prompts.set_prompts([])
	var way := _plank_top() - _plank_foot()
	walker.position = _plank_foot().lerp(_plank_top(), clampf(t, 0.0, 1.0))
	walker.velocity = Vector3(way.x, 0, way.z) / PLANK_SECONDS
	walker.heading = atan2(-way.x, -way.z)
	if t >= 1.0:
		_cast_off()

func _sail(input: WardInput, delta: float) -> void:
	barge.drive(input.rudder(), input.throttle(), delta)
	var says: Array = [["RT", "Throttle"], ["X", "Layout"], ["LB", "Light"]]
	if can_moor():
		says.push_front(["A", "Tie up"])
	_prompts.set_prompts(says)
	if can_moor() and input.act_pressed:
		_from = barge.position
		_from_heading = barge.heading
		_to_heading = DockingPath.way_round(barge.heading, HomePlan.facing(HomePlan.EAST))
		stage = Stage.DOCKING
		_seconds = 0.0
		barge.velocity = Vector3.ZERO
		barge.can_move = false

func _glide(t: float) -> void:
	_prompts.set_prompts([])
	var pose := DockingPath.pose(_from, _from_heading, moored_at(), _to_heading, t, 0.35)
	barge.position = pose.position
	barge.heading = pose.heading
	if t >= 1.0:
		Haptics.play("dock")
		Audio.play_cue("hull_bump")
		tie_up(_to_heading)
		step_ashore()
