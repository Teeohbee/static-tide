class_name Home
extends Zone
# Home: a rooftop over the drowned ward, on foot, with your tug moored at its edge (ADR 0016)

const SCENE := "res://home/home.tscn"
const FIDGETS := {"rui": "stir", "hex": "visor"}
const CITY := ["city_wall", "city_towers", "city_front", "city_crowd", "wheel", "airship"]
const WELCOME := "Home, at dusk. Have a look round and say hello. Your tug's at the edge when you want to head out."

# In the hull's frame: the first sits on the coiled rope
const HAUL_AT: Array[Vector3] = [Vector3(-0.34, 1.26, -2.2), Vector3(0.55, 0.98, -1.95), Vector3(0.12, 1.12, -2.75), Vector3(0.0, 0.97, -1.4)]

var city: Node3D
var haul_on_deck: Node3D
var _drawn_haul: Array = []
var life: HomeLife

func _enter_tree() -> void:
	Parked.is_on = true

func _exit_tree() -> void:
	Parked.is_on = false

func _build_place() -> void:
	back_to = "Back to Home"
	look = WardLook.new()
	look.name = "Look"
	add_child(look)
	_add_the_city()
	var kit := RooftopKit.new()
	kit.build()
	for piece in kit.to_pieces(WardLook.SURFACE):
		add_child(piece)
	life = HomeLife.new()
	add_child(life)
	walk_map = RooftopDecks.new()
	for id: String in RooftopPlan.PEOPLE:
		_add_person(id)
	_moor_the_tug()
	walker = Walker.new()
	walker.name = "Walker"
	add_child(walker)
	_add_sounds()
	painter = WardPainter.new(look)
	add_child(painter)

func _add_the_city() -> void:
	city = Node3D.new()
	city.name = "City"
	add_child(city)
	for part: String in CITY:
		city.add_child((load("res://world_v2/parts/baked/%s.tscn" % part) as PackedScene).instantiate())
	for i in 3:
		var tram: Node3D = (load("res://world_v2/parts/baked/tram.tscn") as PackedScene).instantiate()
		tram.name = "Tram%d" % (i + 1)
		city.add_child(tram)
	(city.get_node("Wheel") as Node3D).position = WardSet.WHEEL

func _add_person(id: String) -> void:
	var figure := HarbourCast.play(id)
	figure.name = id.capitalize()
	figure.position = RooftopPlan.PEOPLE[id][0]
	figure.rotation.y = RooftopPlan.PEOPLE[id][1]
	add_child(figure)
	if id in FIDGETS:
		locals[id] = figure
		FigureIdle.attach(figure, FIDGETS[id])

func _moor_the_tug() -> void:
	barge = Barge.new()
	barge.name = "Barge"
	barge.position = RooftopPlan.TUG
	barge.heading = RooftopPlan.TUG_HEADING
	barge.can_move = false
	add_child(barge)
	barge.go_to_helm()
	barge.fisher.visible = false

func _redress() -> void:
	super()
	if GameState.haul != _drawn_haul:
		_show_the_haul()

func _show_the_haul() -> void:
	_drawn_haul = GameState.haul.duplicate(true)
	if haul_on_deck != null:
		haul_on_deck.free()
	haul_on_deck = Node3D.new()
	haul_on_deck.name = "Haul"
	barge.hull.add_child(haul_on_deck)
	for find: Dictionary in _drawn_haul.slice(-HAUL_AT.size()):
		var thing := SalvageThing.named(find.name)
		if thing == null:
			continue
		var place := haul_on_deck.get_child_count()
		var made := SalvageModel.as_node(thing, thing.balance.x, WardLook.SURFACE)
		haul_on_deck.add_child(made)
		SalvageModel.lay(made, HAUL_AT[place], place)

func _add_sounds() -> void:
	for sound: Array in [["neon", RooftopPlan.RUIS_BAR + Vector3(0, 2.4, 1.6)], ["neon", RooftopPlan.HEXS_BAR + Vector3(0, 3.3, 1.6)],
			["sizzle", RooftopPlan.PEOPLE.rui[0] + Vector3(0, 1.5, 0)], ["gulls", Vector3(24, 12, 40)], ["city", Vector3(0, 30, -138)]]:
		add_child(SoundEmitters.make(sound[0], sound[1]))

func _make_camera_rig() -> CameraRig:
	return HomeCamera.new(camera, barge, walker, walk_map)

func _build_ui() -> void:
	super()
	hud.at_home = true

func _build_mode_controllers() -> void:
	super()
	walking = HomeWalkMode.new(self)
	mode_controllers[Mode.WALK] = walking

func camera_shot() -> CameraRig.Shot:
	if mode == Mode.TITLE:
		return CameraRig.Shot.TITLE
	if is_resting():
		return CameraRig.Shot.REST
	if camera_rig.talk_focus != Vector3.INF and mode in [Mode.DIALOGUE, Mode.MENU]:
		return CameraRig.Shot.TALK
	return CameraRig.Shot.FIRST_PERSON if walking.first_person else CameraRig.Shot.WALK

func _begin_here() -> void:
	walker.place(walk_map, RooftopPlan.STARTS_AT, RooftopPlan.FACING_IN)
	camera_rig.yaw = RooftopPlan.FACING_IN
	snap_camera()

func _run_place(_delta: float) -> void:
	walker.visible = not is_resting() and mode != Mode.OPEN

func _animate_world(delta: float) -> void:
	super(delta)
	WardSet.move_the_city(city, look.time)
	life.move(look.time)

# The day waits for you
func pass_time(_seconds: float) -> void:
	pass

func go_hauling() -> void:
	GameState.cast_off()
	super()

# --- Talk ---

func local_menu(local: String) -> ZoneMenu:
	return HomeStallMenu.new(self, local)

func cabin_menu() -> CabinMenu:
	return TugMenu.new(self)

func passerby(id: String) -> Array:
	return Parked.passerby(id)

func talk_to(local: String) -> void:
	var visit := Story.yuki_visit()
	if local in locals:
		visit = Parked.rui_visit() if local == "rui" else Parked.hex_visit()
	GameState.apply_story_effects(visit.effects)
	GameState.save()
	var sells := local in locals and HomeStallMenu.new(self, local).is_worth_opening()
	play_dialogue(visit.lines, open_menu.bind(local_menu(local)) if sells else _resume_free)

func show_hint(_moment: String) -> bool:
	return false

func _welcome_line() -> String:
	return WELCOME

func _wake_line(when: String) -> String:
	if when == "dusk":
		return "You nap in the cabin until dusk."
	var line := "You sleep until morning. %s today." % Calendar.WEATHER_NAMES[GameState.weather()]
	return line if GameState.haul.is_empty() else line + " Your haul's on the deck. Hex buys salvage."

# --- The opening ---

# In low over the water from the open sea
func cold_open_view(t: float) -> Transform3D:
	var s := clampf(t / ColdOpen.SECONDS, 0.0, 1.0)
	var eye := Vector3(lerpf(6.0, -6.0, s) + sin(t * 0.13) * 0.5, lerpf(4.4, 2.6, s) + sin(t * 0.4) * 0.15, lerpf(66.0, 25.0, s))
	return Transform3D(Basis.looking_at(Vector3(lerpf(-4.0, 1.0, s), lerpf(9.0, 5.4, s), -10.0) - eye), eye)

func hail_view() -> Transform3D:
	var eye := Vector3(-8.2, 3.1, 5.4)
	return Transform3D(Basis.looking_at(RooftopPlan.PEOPLE.rui[0] + Vector3(0.6, 1.4, 0) - eye), eye)

func hail() -> Array:
	return Parked.hail()
