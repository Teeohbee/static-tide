class_name Home
extends Zone
# Home: a rooftop over the drowned ward, on foot, with your tug moored at its edge (ADR 0016)

const SCENE := "res://home/home.tscn"
const FIDGETS := {"rui": "stir", "hex": "visor"}
const CITY := ["city_wall", "city_towers", "city_front", "city_crowd", "wheel", "airship"]
const DUSK_FALLS := 1.1  # Seconds
const MUSIC_ENDS_IN := 0.3  # Seconds, if Home goes while it plays
const MUSIC_FALLS := Vector2(2.5, 0.8)  # Seconds as she sets off, and once you skip that
const WELCOME := "Home, at dusk. Have a look round and say hello. Your tug's at the edge when you want to head out."
const NEWS := {  # Flag -> what's said once
	"told_of_salvage": "Your haul's on the deck. Hex buys salvage.",
	"told_of_signs": "Hex could mend that sign.",
	"told_of_items": "Somebody up here lost something you've found.",
}

# In the hull's frame: the first sits on the coiled rope
const HAUL_AT: Array[Vector3] = [Vector3(-0.34, 1.26, -2.2), Vector3(0.55, 0.98, -1.95), Vector3(0.12, 1.12, -2.75), Vector3(0.0, 0.97, -1.4), Vector3(0.0, 0.98, -3.15), Vector3(-0.1, 1.5, -2.15)]

var city: Node3D
var haul_on_deck: Node3D
var _drawn_haul: Array = []
var keepsakes := Keepsakes.new()
var signs := RoofSigns.new()
var evening_is_due := false  # Hex has bought or mended something, so dusk falls on leaving the counter
var signs_due: Array[String] = []  # Mended, and dark until then
var life: HomeLife
var talk := HomeTalk.new()
var passing: HomePassageMode
var music := HomeMusic.new()
var _had_everything := false  # When this visit began
var orders_due: Array[String] = []  # Paid for at the kiosk, and not on the tug yet

func _build_place() -> void:
	music.rng.randomize()
	back_to = "Back to Home"
	look = WardLook.new()
	look.name = "Look"
	add_child(look)
	_add_the_city()
	var kit := RooftopKit.new()
	kit.build()
	for piece in kit.to_pieces(WardLook.SURFACE):
		add_child(piece)
	add_child(Kiosk.new())
	life = HomeLife.new()
	add_child(life)
	walk_map = RooftopDecks.new()
	add_child(keepsakes)
	add_child(signs)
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
	(city.get_node("Wheel") as Node3D).position = WardCity.WHEEL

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
	barge = MooredTug.new()
	barge.name = "Barge"
	barge.position = RooftopPlan.TUG
	barge.heading = RooftopPlan.TUG_HEADING
	barge.can_move = false
	barge.surface = WardLook.SURFACE
	add_child(barge)
	barge.rhoda.redrawn.connect(look.lamps_moved)
	barge.dress(GameState.upgrades)
	var screens := DeckScreens.new(barge)
	add_child(screens)
	screens.power(false)

func _redress() -> void:
	super()
	if _on_the_tug() != _drawn_haul:
		_show_the_haul()
	if keepsakes.show_only(GameState.treasures):
		(walk_map as RooftopDecks).keepsakes = keepsakes.shown()
		look.lamps_moved()
		_step_clear()
	var hung: Array[String] = []
	hung.assign(Treasures.ids(Treasures.SIGN).filter(func(id: String) -> bool: return Treasures.is_home(GameState.treasures, id) and id not in signs_due))
	if signs.show_only(hung):
		look.lamps_moved()

func _fitted() -> Dictionary:
	var fitted := GameState.upgrades.duplicate()
	for id in orders_due:
		fitted.erase(id)
	return fitted

# What's returned can land where you're standing
func _step_clear() -> void:
	var at := Vector2(walker.position.x, walker.position.z)
	walk_map.near_y = walker.position.y
	if walk_map.can_stand(at):
		return
	for i in 64:
		var p := at + Vector2.from_angle(i * TAU / 16.0) * 0.3 * (1.0 + floorf(i / 16.0))
		if walk_map.can_stand(p):
			walker.place(walk_map, Vector3(p.x, walker.position.y, p.y), walker.heading)
			return

# The names of what's lying there: what somebody lost, then the latest salvage in the room that's left
func _on_the_tug() -> Array:
	var names := Treasures.aboard(GameState.treasures).slice(0, HAUL_AT.size()).map(func(it: Dictionary) -> String: return it.name)
	var room := HAUL_AT.size() - names.size()
	return names + GameState.haul.slice(maxi(GameState.haul.size() - room, 0)).map(func(find: Dictionary) -> String: return find.name)

func _show_the_haul() -> void:
	_drawn_haul = _on_the_tug()
	if haul_on_deck != null:
		haul_on_deck.free()
	haul_on_deck = Node3D.new()
	haul_on_deck.name = "Haul"
	barge.hull.add_child(haul_on_deck)
	for found: String in _drawn_haul:
		var thing := SalvageThing.named(found)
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
	return HomeCamera.new(camera, barge, walker)

func _build_mode_controllers() -> void:
	super()
	walking = HomeWalkMode.new(self)
	mode_controllers[Mode.WALK] = walking
	mode_controllers[Mode.OPEN] = HomeOpenMode.new(self)
	mode_controllers[Mode.SIGNS] = HomeSignsMode.new(self)
	passing = HomePassageMode.new(self)
	mode_controllers[Mode.PASSAGE] = passing
	mode_controllers[Mode.DELIVERY] = HomeDeliveryMode.new(self)

func camera_shot() -> CameraRig.Shot:
	if mode == Mode.TITLE:
		return CameraRig.Shot.TITLE
	if is_resting():
		return CameraRig.Shot.REST
	if camera_rig.talk_focus != Vector3.INF and mode in [Mode.DIALOGUE, Mode.MENU]:
		return CameraRig.Shot.TALK
	return CameraRig.Shot.FIRST_PERSON if walking.first_person else CameraRig.Shot.WALK

func _begin_here() -> void:
	evening_is_due = false
	signs_due.clear()
	orders_due.clear()
	music.is_first_morning = first_morning
	first_morning = false
	_redress()
	_had_everything = _has_everything()
	walker.place(walk_map, RooftopPlan.STARTS_AT, RooftopPlan.FACING_IN)
	camera_rig.yaw = RooftopPlan.FACING_IN
	snap_camera()

func _run_place(delta: float) -> void:
	walker.visible = not is_resting() and mode not in [Mode.OPEN, Mode.SIGNS, Mode.PASSAGE, Mode.DELIVERY]
	if walker.visible:
		barge.fisher.visible = false
	passing.advance(delta)
	_play_the_music(delta)

func _animate_world(delta: float) -> void:
	super(delta)
	WardCity.move(city, look.time)
	life.move(look.time)

func go_hauling() -> void:
	GameState.cast_off()
	super()

func _put_to_sea() -> void:
	menu.close()
	current_menu = null
	await fx.blink(func() -> void:
		_apply_time_of_day(true)
		_set_mode(Mode.PASSAGE)
		Music.stop(MUSIC_FALLS.x)
		passing.leave())
	await passing.over
	Music.stop(MUSIC_FALLS.y)

func _come_alongside() -> void:
	_set_mode(Mode.PASSAGE)
	passing.arrive()
	passing.over.connect(func() -> void:
		passing.finish()
		_resume_free(), CONNECT_ONE_SHOT)

# --- Talk ---

func progress() -> Array[String]:
	var lines: Array[String] = []
	for line: Array in [["RETURNED", Treasures.ITEM], ["SIGNS LIT", Treasures.SIGN]]:
		lines.append("%s %d OF %d" % [line[0], Treasures.how_many_home(GameState.treasures, line[1]), Treasures.ids(line[1]).size()])
	return lines

func local_menu(_local: String) -> ZoneMenu:
	return HomeStallMenu.new(self)

func cabin_menu() -> CabinMenu:
	return TugMenu.new(self)

func passerby(id: String) -> Array:
	var had := Treasures.how_many_home(GameState.treasures, Treasures.ITEM)
	var lines := talk.next(id)
	if Treasures.how_many_home(GameState.treasures, Treasures.ITEM) > had:
		Audio.play_cue(HaulSound.TUNES[id])
		Haptics.play("returned")
	GameState.save()
	return lines

func talk_to(local: String) -> void:
	play_dialogue(passerby(local), open_menu.bind(local_menu(local)) if local == "hex" else _resume_free)

func _welcome_line() -> String:
	return WELCOME

func _wake_line(when: String) -> String:
	if when == "dusk":
		return "You nap in the cabin until dusk."
	return " ".join(_news().map(func(told: String) -> String: return NEWS[told]))

# What's come home that you haven't been told about before
func _news() -> Array:
	var is_aboard := {
		"told_of_salvage": not GameState.haul.is_empty(),
		"told_of_signs": not Treasures.aboard(GameState.treasures, Treasures.SIGN).is_empty(),
		"told_of_items": not Treasures.aboard(GameState.treasures, Treasures.ITEM).is_empty(),
	}
	return NEWS.keys().filter(func(told: String) -> bool: return is_aboard[told] and not GameState.flag(told))

func _say_on_waking(when: String) -> void:
	if mode == Mode.PASSAGE:
		await passing.over
	if when == "dusk":
		super(when)
		return
	var news := _news()
	if news.is_empty():
		return
	super(when)
	for told: String in news:
		GameState.set_flag(told)
	GameState.save()

# --- Music ---

func _music_place() -> HomeMusic.Place:
	match mode:
		Mode.TITLE:
			return HomeMusic.Place.TITLE
		Mode.OPEN:
			var opening := mode_controllers[Mode.OPEN] as HomeOpenMode
			if opening.elapsed <= 0.0:  # Behind the cut from the title
				return HomeMusic.Place.TITLE
			return HomeMusic.Place.CARD if opening.is_cut_short else HomeMusic.Place.OPENING
		Mode.PASSAGE:
			return HomeMusic.Place.AWAY
	return HomeMusic.Place.HOME

# Mended signs count once they're up
func _has_everything() -> bool:
	return keepsakes.shown().size() + signs.shown().size() == Treasures.all().size()

func _play_the_music(delta: float) -> void:
	music.returned = keepsakes.shown()
	music.lit.assign(signs.shown().filter(signs.is_lit))
	music.is_everything_home = _has_everything() and not _had_everything
	music.is_evening = GameState.phase() == Clock.Phase.DUSK
	var was := music.piece
	var now := music.step(_music_place(), delta, Music.is_sounding())
	if now == "morning" and was != now:
		Music.play(now)
		Music.play_on_the_beat("home", HomeMusic.TWO_BARS, HomeMusic.FALLS_OTHERWISE, music.layers())
	elif now != was and not (was == "morning" and now == "home"):
		Music.play(now, HomeMusic.RISES.get(now, 0.0), HomeMusic.falls_in(was, now), music.layers())
	Music.mix(music.layers())

func _exit_tree() -> void:
	Music.stop(MUSIC_ENDS_IN)

# --- Dusk ---

func hand_hex_the_sign(id: String) -> void:
	signs_due.append(id)
	evening_is_due = true
	GameState.hand_over(id)
	GameState.save()
	Audio.play_cue("gift")

# The day's business is done: the light goes, the lamps come on, and any sign just mended lights up
func bring_on_dusk() -> void:
	evening_is_due = false
	menu.close()
	current_menu = null
	_resume_free()
	await fx.slow_fade(func() -> void:
		if GameState.phase() == Clock.Phase.DAY:
			GameState.hour = Clock.DUSK_START
			GameState.save()
			_apply_time_of_day(true)
			_start_dusk_wave()
		if signs_due.is_empty():
			return
		var mode_for_it := mode_controllers[Mode.SIGNS] as HomeSignsMode
		mode_for_it.due.assign(signs_due)
		signs_due.clear()
		_redress()
		for id in mode_for_it.due:
			signs.light(id, false)
		_set_mode(Mode.SIGNS)
	, "", "", 0.0, DUSK_FALLS)

func back_on_the_roof() -> void:
	_resume_free()
	snap_camera()

static func sign_view(id: String) -> Transform3D:
	var at: Vector3 = RooftopPlan.SIGNS[id][0]
	var eye := at + Basis(Vector3.UP, RooftopPlan.SIGNS[id][1]) * (RooftopPlan.SIGNS[id][2] as Vector3)
	return Transform3D(Basis.looking_at(at - eye), eye)

# --- The kiosk ---

static func on_the_tug(at: Vector3) -> Vector3:
	return RooftopPlan.TUG + Basis(Vector3.UP, RooftopPlan.TUG_HEADING) * at

static func order_view(id: String) -> Transform3D:
	var at := on_the_tug(RooftopPlan.ORDERS[id][0])
	var eye := on_the_tug(RooftopPlan.ORDERS[id][0] + RooftopPlan.ORDERS[id][1])
	return Transform3D(Basis.looking_at(at - eye), eye)

func fit_the_tug() -> void:
	_redress()

func leave_the_kiosk() -> void:
	close_menu_and_resume()
	if not orders_due.is_empty():
		blink_to(_set_mode.bind(Mode.DELIVERY))

# --- The opening ---

# In low over the water from the open sea
func cold_open_view(t: float) -> Transform3D:
	var s := clampf(t / HomeOpenMode.SECONDS, 0.0, 1.0)
	var eye := Vector3(lerpf(6.0, -6.0, s) + sin(t * 0.13) * 0.5, lerpf(4.4, 2.6, s) + sin(t * 0.4) * 0.15, lerpf(66.0, 25.0, s))
	return Transform3D(Basis.looking_at(Vector3(lerpf(-4.0, 1.0, s), lerpf(9.0, 5.4, s), -10.0) - eye), eye)

func hail_view() -> Transform3D:
	var eye := Vector3(-8.2, 3.1, 5.4)
	return Transform3D(Basis.looking_at(RooftopPlan.PEOPLE.rui[0] + Vector3(0.6, 1.4, 0) - eye), eye)

func hail() -> Array:
	return HomeTalk.hail()
