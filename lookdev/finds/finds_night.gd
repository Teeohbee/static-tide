extends "res://lookdev/night/night_sail.gd"
# Throwaway: one night of spotting things in the water, bringing them up and carrying them home, with each idea on a switch.
#   Y or Tab: the next way of showing what's below. LB or C: the next way of hauling. A: hook it, haul, carry in. X: start again.
# At home, LB swaps ideas and A puts a thing out. FindsPilot has the switches for playing, filming and measuring it.

enum Doing { SAILING, HAULING, LOOKING, AT_HOME }

static var HAULS: Array[GDScript] = [BalanceHaul, TowHaul, TodayHaul]
const WITHIN := 8.0  # Metres from the hook to a thing it can reach
const SLOW := 1.4
const HOME_WITHIN := 22.0
const ASIDE := 5.0  # The tug lies this far off what it lifts...
const EYE := Vector3(0, 7.2, 5.2)  # ...and the camera looks down on it from the tug's side
const STERN := 4.6
const DAVIT := Vector3(0, 2.6, 4.2)
const DECK := [Vector3(0.0, 1.15, -2.2), Vector3(0.7, 1.15, -1.2), Vector3(-0.7, 1.15, -1.2), Vector3(0.0, 1.5, -1.7), Vector3(0.6, 1.5, -2.4), Vector3(-0.6, 1.5, -2.4)]
const SIGN_WIDTH := {true: 6.0, false: 3.2}
const CARD_LIFTS := 1.6
const LAMP_TURNS := 1.5  # Radians a second
const LAMP_SWING := 2.4

var book := FindsBook.new()
var places: Array[Vector2] = []
var spots: Array[Dictionary] = []  # A find, with `at` and the nodes drawn for it
var stowed: Array[Node3D] = []
var doing := Doing.SAILING
var haul: FindsHaul
var haul_kind := 0
var spot := {}
var hud: FindsHud
var table: FindsTable
var seconds := {"sailing": 0.0, "hauling": 0.0, "looking": 0.0, "at home": 0.0}
var lamp := 0.0  # Which way the lamp points off the bow, to port
var _act_was := false
var _wait_for_release := false
var _cable: MeshInstance3D
var _hook: MeshInstance3D
var _side := 1.0  # Which side of the thing the tug lies
var _lifted := 0.0
var _aside_from := Vector3.ZERO

func _init() -> void:
	look.free()
	look = FindsLook.new()

func _ready() -> void:
	places = Spots.new(map).places
	hud = FindsHud.new()
	table = FindsTable.new()
	super()
	add_child(hud)
	add_child(table)
	table.closed.connect(cast_off)
	_cable = _made_of(CylinderMesh.new(), Color(0.55, 0.5, 0.42))
	(_cable.mesh as CylinderMesh).top_radius = 0.035
	(_cable.mesh as CylinderMesh).bottom_radius = 0.035
	(_cable.mesh as CylinderMesh).height = 1.0
	_hook = _made_of(SphereMesh.new(), Color(1.0, 0.8, 0.45))
	(_hook.mesh as SphereMesh).radius = 0.22
	(_hook.mesh as SphereMesh).height = 0.44
	_say_which()

func _pilot() -> NightPilot:
	return FindsPilot.asked_for(self)

func finds_look() -> FindsLook:
	return look as FindsLook

func _made_of(mesh: Mesh, colour: Color) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.material_override = PartKit.glow_material(colour, 0.6)
	made.visible = false
	add_child(made)
	return made

func cast_off() -> void:
	super()
	doing = Doing.SAILING
	haul = null
	hud.visible = true
	hud.show_find({}, book)
	finds_look().hook_at = Vector3.INF
	for node in stowed:
		node.queue_free()
	stowed.clear()
	for old in spots:
		_clear(old)
	spots = book.deal(places)
	for find in spots:
		_lay(find)
	_show_signs()

func _clear(find: Dictionary) -> void:
	for part: String in ["thing_node", "room_node"]:
		if is_instance_valid(find.get(part)):
			(find[part] as Node).queue_free()

func _lay(find: Dictionary) -> void:
	find.gap = book.rng.randf_range(-PI, PI)
	find.turn = book.rng.randf_range(-PI, PI)
	var kit := ThingsKit.new(int(find.at.x) + 700)
	kit.room(find.gap)
	kit.thing(find)
	var room := kit.piece("room", look.surface)
	room.position = Vector3(find.at.x, 0, find.at.y)
	add_child(room)
	var thing := kit.piece("thing", look.surface)
	thing.position = Vector3(find.at.x, -FindsHaul.FULL_DEPTH, find.at.y)
	thing.rotation.y = find.turn
	add_child(thing)
	find.room_node = room
	find.thing_node = thing

func _show_signs() -> void:
	finds_look().signs.assign(spots.filter(func(find: Dictionary) -> bool: return haul == null or find != spot).map(func(find: Dictionary) -> Vector3: return Vector3(find.at.x, find.at.y, SIGN_WIDTH[find.big])))

# --- Each frame ---

func _process(delta: float) -> void:
	if doing != Doing.AT_HOME:
		super(delta)
	seconds[["sailing", "hauling", "looking", "at home"][doing]] += delta
	var held := Input.is_action_pressed("act")
	var act := WardInput.for_frame(held, _act_was)
	_act_was = held
	_wait_for_release = _wait_for_release and held
	if Input.is_action_just_pressed("fish_log") and doing == Doing.SAILING:
		finds_look().sort = ((finds_look().sort + 1) % FindsLook.Sort.size()) as FindsLook.Sort
		_say_which()
	if Input.is_action_just_pressed("next_target") and doing == Doing.SAILING:
		haul_kind = (haul_kind + 1) % HAULS.size()
		_say_which()
	match doing:
		Doing.SAILING:
			_sail_on(act)
		Doing.HAULING:
			_haul(delta, held and not _wait_for_release)
		Doing.LOOKING:
			_look_it_over(delta, act)
		Doing.AT_HOME:
			table.play()
			if Input.is_action_just_pressed("pause"):
				get_tree().quit()
	_draw_cable()

func _say_which() -> void:
	hud.say_which("Y  %s     LB  %s" % [FindsLook.SORTS[finds_look().sort], HAULS[haul_kind].title()])

func _drive(input: WardInput, delta: float) -> void:
	if doing == Doing.SAILING or (haul != null and haul.uses_the_boat()):
		super(input, delta)
	else:
		barge.velocity = barge.velocity.move_toward(Vector3.ZERO, 3.0 * delta)

func _look(push: Vector2, delta: float) -> void:
	if finds_look().sort == FindsLook.Sort.LAMP and doing == Doing.SAILING:
		lamp = clampf(lamp - push.x * LAMP_TURNS * delta, -LAMP_SWING, LAMP_SWING)
		point_the_lamp()
		rig.swing = lerp_angle(rig.swing, lamp * 0.5, 1.0 - exp(-4.0 * delta))
		push.x = 0.0
	if doing in [Doing.HAULING, Doing.LOOKING] and not haul.uses_the_boat():
		var at := _thing_at()
		var eye := at + _towards_tug() * EYE.z + Vector3(0, EYE.y, 0)
		var aim := Vector3(at.x, lerpf(-2.6, 1.2, _lifted), at.z)
		var view := Transform3D(Basis.looking_at(aim - eye), eye)
		rig.camera.global_transform = rig.camera.global_transform.interpolate_with(view, 1.0 - exp(-3.5 * delta))
		return
	if haul != null:
		_look_down_on_the_tow(delta)
		return
	super(push, delta)

# High enough to see the tug, the thing and the walls round it at once
func _look_down_on_the_tow(delta: float) -> void:
	var middle := barge.position.lerp(Vector3(_thing_at().x, 0, _thing_at().z), 0.72)
	var eye := middle - barge.forward() * 7.0 + Vector3(0, 15.0, 0)
	if doing == Doing.LOOKING:
		eye = _thing_at() - barge.forward() * 5.5 + Vector3(0, 5.0, 0)
		middle = _thing_at()
	var view := Transform3D(Basis.looking_at(middle - eye), eye)
	rig.camera.global_transform = rig.camera.global_transform.interpolate_with(view, 1.0 - exp(-3.0 * delta))

func point_the_lamp() -> void:
	var way := barge.heading + lamp
	finds_look().beam_way = Vector2(-sin(way), -cos(way))

func hook_point() -> Vector2:
	var stern := barge.position - barge.forward() * STERN
	return Vector2(stern.x, stern.z)

func _nearest() -> Dictionary:
	var nearest := {}
	var best := WITHIN
	for find in spots:
		var away: float = minf(find.at.distance_to(hook_point()), find.at.distance_to(Vector2(barge.position.x, barge.position.z)))
		if away < best:
			best = away
			nearest = find
	return nearest

func _sail_on(act: WardInput) -> void:
	var near := _nearest()
	var is_home := Vector2(barge.position.x, barge.position.z).length() < HOME_WITHIN and not book.aboard.is_empty()
	if is_home:
		hud.prompt("A", "Carry it in")
	elif near.is_empty():
		hud.prompt("", "")
	elif barge.velocity.length() > SLOW:
		hud.prompt("", "Something's below. Ease off")
	else:
		hud.prompt("A", "Lower the hook")
	if not act.act_pressed:
		return
	if is_home:
		doing = Doing.AT_HOME
		hud.prompt("", "")
		hud.visible = false
		table.open(book)
	elif not near.is_empty() and barge.velocity.length() <= SLOW:
		_begin(near)

func _begin(find: Dictionary) -> void:
	spot = find
	doing = Doing.HAULING
	haul = HAULS[haul_kind].new(find)
	_lifted = 0.0
	_show_signs()
	_wait_for_release = true
	var towards := (Vector2(barge.position.x, barge.position.z) - spot.at as Vector2)
	_side = 1.0 if towards.dot(_across()) >= 0.0 else -1.0
	_aside_from = barge.position
	if haul is TowHaul:
		(haul as TowHaul).gap = spot.gap
	Audio.play_cue("hook_thunk")

# Across the thing's length, on the water
func _across() -> Vector2:
	return Vector2(sin(spot.turn), cos(spot.turn))

func _towards_tug() -> Vector3:
	return Vector3(_across().x, 0, _across().y) * _side

func _thing_at() -> Vector3:
	return (spot.thing_node as Node3D).position

func _haul(delta: float, act: bool) -> void:
	var stick := Vector2(Input.get_axis("move_left", "move_right"), 0)
	if haul is TowHaul:
		var tow := haul as TowHaul
		var was := hook_point()
		tow.boat = was - spot.at
		tow.boat_velocity = Vector2(barge.velocity.x, barge.velocity.z)
		_hear(tow.step(delta, act, stick))
		var moved: Vector2 = tow.boat + spot.at - was
		barge.position += Vector3(moved.x, 0, moved.y)
		barge.velocity = Vector3(tow.boat_velocity.x, 0, tow.boat_velocity.y)
	else:
		_lie_aside(delta)
		_hear(haul.step(delta, act, stick * _side))
	_draw_the_thing(delta)
	hud.prompt("A" if not haul.uses_the_boat() else "", haul.says())
	hud.show_strain(haul.strain if haul is TodayHaul else 0.0)
	if haul.strain > 0.05:
		Audio.strain_cable(haul.strain)
	if haul.landed:
		_landed()

# The tug drifts clear of what it's lifting, so it can be seen
func _lie_aside(delta: float) -> void:
	var at := Vector2(barge.position.x, barge.position.z)
	var off: float = (at - spot.at as Vector2).dot(_across()) * _side
	if off < ASIDE:
		var next := barge.position + _towards_tug() * minf(1.6 * delta, ASIDE - off)
		if map.clearance(Vector2(next.x, next.z)) > WardPlaces.HULL_RADIUS:
			barge.position = next

func _hear(events: Array[String]) -> void:
	for event in events:
		match event:
			"hooked":
				Audio.play_cue("hook_thunk")
			"tips", "caught", "tell":
				Audio.play_cue("line_hit")
				Haptics.play("haul_hit")
			"free":
				Audio.play_cue("bite_splash")
				Haptics.play("haul_land")
			FindsHaul.SANK:
				Audio.play_cue("cast_plop")
				Haptics.play("haul_snap")
			FindsHaul.LANDED:
				Audio.play_cue("land_splash")
				Haptics.play("haul_land")

func _draw_the_thing(delta: float) -> void:
	var node := spot.thing_node as Node3D
	var at := Vector2.ZERO
	if haul is TowHaul:
		at = (haul as TowHaul).at
	node.position = Vector3(spot.at.x + at.x, lerpf(node.position.y, -haul.depth, 1.0 - exp(-9.0 * delta)), spot.at.y + at.y)
	node.rotation = Vector3(0, spot.turn, -haul.tilt)
	var hook := _hook_at()
	finds_look().hook_at = hook + Vector3(0, 0.8, 0)

func _hook_at() -> Vector3:
	var node := spot.thing_node as Node3D
	var along := 0.0
	var above := 0.3
	if haul is BalanceHaul:
		along = (haul as BalanceHaul).hook
		above = 0.3 if (haul as BalanceHaul).hooked else 0.75
	return node.transform * Vector3(along, above, 0)

func _landed() -> void:
	doing = Doing.LOOKING
	_lifted = 0.0
	Audio.play_cue("data_messy" if spot.kind == "salvage" else "data_catch")
	hud.show_find(spot, book)

# It hangs over the water while you see what it is; then aboard, or back down if there's no room
func _look_it_over(delta: float, act: WardInput) -> void:
	_lifted = move_toward(_lifted, 1.0, delta)
	var node := spot.thing_node as Node3D
	node.position.y = lerpf(0.0, CARD_LIFTS, smoothstep(0.0, 1.0, _lifted))
	node.rotation.z = lerpf(node.rotation.z, 0.0, 1.0 - exp(-2.0 * delta))
	node.rotation.y += delta * 0.35
	finds_look().hook_at = node.position + Vector3(0, 1.2, 0.6)
	var room := book.fits(spot)
	hud.prompt("A", "Bring it aboard" if room else "No room. Let it back down")
	if not act.act_pressed or _lifted < 0.6:
		return
	if room:
		_stow(node)
	else:
		node.position = Vector3(spot.at.x, -FindsHaul.FULL_DEPTH, spot.at.y)
		node.rotation = Vector3(0, spot.turn, 0)
		Audio.play_cue("cast_plop")
	hud.show_find({}, book)
	haul = null
	_show_signs()
	doing = Doing.SAILING
	finds_look().hook_at = Vector3.INF

func _stow(node: Node3D) -> void:
	Audio.play_cue("fish_flop")
	node.reparent(barge.hull)
	stowed.append(node)
	node.position = DECK[book.aboard.size() % DECK.size()]
	node.rotation = Vector3(0, PI / 2.0 + 0.2 * book.aboard.size(), 0)
	node.scale = Vector3.ONE * 0.62
	book.aboard.append(spot)
	spots.erase(spot)
	(spot.room_node as Node).queue_free()
	_show_signs()
	if book.used() >= FindsBook.HOLD:
		has_turned = true  # A full hold is enough: day breaks on the way back

func _draw_cable() -> void:
	var is_out := doing in [Doing.HAULING, Doing.LOOKING]
	_cable.visible = is_out
	_hook.visible = is_out
	if not is_out:
		return
	var from := barge.hull.global_transform * DAVIT
	var to := _hook_at()
	_hook.position = to
	var along := to - from
	var up := along.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	_cable.global_transform = Transform3D(Basis(side, up * along.length(), side.cross(up)), (from + to) * 0.5)
