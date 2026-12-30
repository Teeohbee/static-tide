class_name NightOut
extends MenuHost
# A night's hauling: out over the drowned ward at dusk, a few things off the bed, and home by daybreak

const SCENE := "res://night/night_out.tscn"
const DUSK := 19.15
const NIGHT := 21.8
const SMALL_HOURS := 27.7  # The next day's hours carry on past 24
const DAWN := 30.4
const DAWN_BY := 0.92  # Share of the way home
const NIGHT_PASSES := 0.5  # Hours a second, at most
const LIGHT_CHANGES := 0.12
const LAMPS_OUT := Vector2(28.8, 30.3)
const WET := 0.4  # How hard it has to rain ashore to rain out here too
const FAR := 3000.0
const NEAR := 0.1
const CASTS_OFF := atan2(30.0, -27.5)  # Out past the buoy
const RUNS_IN := 5.5  # Metres a second as the night opens
const OPENS_AT := 0.7  # Of the throttle, till it's yours
const COMES_ROUND := 3.4  # Seconds for the camera to swing from her bow to astern
const FROM_THE_BOW := 2.5  # Radians round
const LOOKS_DOWN := 0.3
const SAILS_OFF := 2.6  # Seconds you watch her go before it fades
const FLASH := Vector2(3.0, 1.0)  # Seconds from one to the next, and how long each lasts
const TRAM_TRACK := 1000.0
const LAMP_HANGS := Vector3(1.3, 13.3, 0)  # From the foot of the lantern's mast
const LAMP_TURNS := 1.5  # Radians a second
const LAMP_SWING := 2.4
const SIGN_WIDTHS := Vector2(3.2, 6.0)  # Of still water, over the smallest thing and the biggest
const THING_WIDTHS := Vector2(0.8, 2.6)
const CARD_AFTER := 1.1  # Seconds to see it come up
const DRIPS := Vector2(1.0, 3.0)  # Seconds up when the dripping's first heard, and when it's all there is
const GOES_OVER := 3.5  # How fast the camera moves between the sail and the console
# Where things are stowed, in the hull's frame
const STOWED_AT: Array[Vector3] = [Vector3(-0.5, 0.96, -1.6), Vector3(0.5, 0.98, -1.8), Vector3(0.0, 1.10, -2.7), Vector3(0.0, 1.45, -1.5), Vector3(0.0, 0.98, -3.15), Vector3(-0.1, 1.5, -2.15)]
const ONLY_AT_HOME: Array[String] = ["text_speed", "brisk_walk"]
const STEADINESS: Array[float] = [1.0, 0.5, 0.0]  # GameSettings.EFFECTS_*

var map := NightMap.new()
var places: HaulPlaces
var night: HaulNight
var sea := NightSea.new()
var music: NightMusic
var look := NightLook.new()
var barge := HaulTug.new()
var deck: HaulDeck
var rig: NightCamera
var hud := NightHud.new()
var buoy_mark := BuoyMark.new()
var focus_pause := FocusPause.new()
var rng := RandomNumberGenerator.new()
var hour := DUSK
var lamp := 0.0  # Which way the lamp points off the bow, to port
var wants_full := false
var drop := WinchDrop.new()
var gaps := GapSound.new()
var sound: HaulSound
var still := StillSound.new()
var since := 0.0  # Seconds in this stage
var leaving := false
var _waits_for_release := false
var _act_was_down := false
var _winch_is_on := false  # With the winch on toggle
var _needs_telling_to_stop := false
var _catch: Node3D
var _stowed := 0
var _aside := 0.0  # 0 following the tug to 1 at the console
var _sail_view := Transform3D.IDENTITY  # Where the sail's own camera has got to
var _round := 1.0  # 0 off her bow as the night opens, to 1 astern
var _left_from := Transform3D.IDENTITY  # Where the camera stays as she makes for Home
var _gone_for := -1.0  # Seconds since, or below 0
var _trams: Array[Node3D] = []
var _airship: Node3D
var _buoy: Node3D
var _buoy_lamp: Node3D
var _bell := BuoySound.new()

func _init() -> void:
	rng.randomize()
	menu = ChoiceMenu.new()
	fx = ScreenFx.new()
	places = HaulPlaces.new(map)
	deck = HaulDeck.new(barge, look)

func _ready() -> void:
	settings = GameSettings.load_from(Zone.settings_path)
	on_a_deck_screen = GameSettings.on_a_deck_screen()
	look.sea = sea
	sea.gusts.still = look.still
	add_child(look)
	_build()
	barge.name = "Barge"
	barge.hull_shape = NightHull.new(map)
	barge.sea = sea
	add_child(barge)
	barge.max_speed = Upgrades.stat(GameState.upgrades, "engine", "speed", Barge.MAX_SPEED)
	barge.accel = Upgrades.stat(GameState.upgrades, "engine", "accel", Barge.ACCEL)
	look.tug = barge.hull
	look.movers.assign([barge.hull])
	add_child(deck)
	deck.power(false)
	deck.face.pinged.connect(_on_pinged)
	_add_camera()
	var painter := WardPainter.new(look)
	add_child(painter)
	painter.paint_all(self)
	_add_the_screen()
	apply_settings()
	Ambience.set_indoors(false)
	Ambience.on_water = true
	cast_off(GameState.weather())
	_run_in()
	fx.come_up("NIGHT %02d" % GameState.day, "OUT HAULING", 1.0)

func _add_camera() -> void:
	var camera := Camera3D.new()
	camera.fov = Zone.FOV
	camera.near = NEAR
	camera.far = FAR
	add_child(camera)
	look.follow(camera)
	rig = NightCamera.new(camera, barge, map)

func _add_the_screen() -> void:
	add_child(hud)
	hud.add_child(buoy_mark)
	var over := CanvasLayer.new()
	over.layer = 2
	add_child(over)
	over.add_child(menu)
	menu.chosen.connect(_on_menu_chosen)
	focus_pause.allowed = func() -> bool: return not menu.is_open()
	over.add_child(focus_pause)
	add_child(fx)
	_add_remap_capture()

func apply_settings() -> void:
	super()
	look.light_touch = uses_deck_preset()
	look.ink_on_people = settings.ink_on_people
	rig.steadiness = STEADINESS[settings.screen_effects]
	look.screen_effects = settings.screen_effects
	buoy_mark.apply_text_size()
	buoy_mark.is_calm = settings.screen_effects != GameSettings.EFFECTS_FULL
	hud.apply_text_size()
	deck.face.is_calm = settings.screen_effects != GameSettings.EFFECTS_FULL
	if hud.card.visible:
		hud.show_card(night.current.haul.thing, night.what_it_fetched())

func settings_left_out() -> Array:
	return super() + ONLY_AT_HOME

func _build() -> void:
	var kit := NightKit.new(map)
	kit.build()
	for piece: MeshInstance3D in kit.to_pieces(look.surface):
		if piece.name.begins_with("city"):
			piece.layers = WardLook.CITY_LAYER
		add_child(piece)
	add_child(SunkenCells.new(map, look.surface, barge))
	for i in 3:
		_trams.append(_baked("tram"))
	_airship = _baked("airship")
	_buoy = get_node("buoy")
	_buoy_lamp = get_node("buoy_lamp")
	(get_node("lantern_lamp") as Node3D).position = Vector3(NightMap.LANTERN.x, 0, NightMap.LANTERN.y) + LAMP_HANGS

func _baked(part: String) -> Node3D:
	var made: Node3D = (load("res://world_v2/parts/baked/%s.tscn" % part) as PackedScene).instantiate()
	add_child(made)
	return made

static func swell_in(weather: String) -> float:
	return NightSea.SWELLS[weather]

# Fog stays home, where nobody has to find the buoy through it
static func sky_in(weather: String) -> String:
	return weather if Calendar.RAIN[weather] >= WET else "sunset"

func cast_off(weather: String) -> void:
	sea.swell = swell_in(weather)
	sea.gusts.cast_off(weather)
	look.wear(sky_in(weather))
	look.afterglow = float(weather == "sunset")
	look.haze = float(weather == "fog")
	barge.bob_scale = minf(WeatherLook.LOOKS[sky_in(weather)].bob, 1.0)  # A real swell does the rest
	Ambience.set_weather(sky_in(weather))
	settle_astern()
	barge.heading = CASTS_OFF
	rig.snap(CameraRig.Shot.SAIL)
	_sail_view = rig.camera.global_transform
	night = HaulNight.new(rng, places.deal(rng, HaulNight.THINGS, GameState.is_first_night()), NightDeal.deal(rng, HaulNight.THINGS, GameState.treasures, GameState.is_first_night(), GameState.kinds))
	_needs_telling_to_stop = GameState.is_first_night()
	night.hold = int(Upgrades.stat(GameState.upgrades, "hold", "holds"))
	night.lifts = Upgrades.stat(GameState.upgrades, "haul_winch", "lifts")
	night.knocks = Upgrades.stat(GameState.upgrades, "haul_winch", "knocks")
	sound = HaulSound.new(Upgrades.level(GameState.upgrades, "haul_winch"))
	_start_the_music()
	look.beam_reach = Upgrades.stat(GameState.upgrades, "lamp", "reach")
	hud.hint("Look for still water. Something's under it. The flashing green buoy is your way home." if GameState.is_first_night() else "")
	still = StillSound.new()
	_show_signs()
	_show_the_night()

# --- Each frame ---

func _process(delta: float) -> void:
	since += delta
	sea.time += delta
	sea.gusts.step(barge.at(), Vector2(barge.velocity.x, barge.velocity.z), night.stage == HaulNight.Stage.SAILING and not (menu.is_open() or leaving), delta)
	var act := Input.is_action_pressed("act")
	var input := WardInput.for_frame(act, _act_was_down)
	_act_was_down = act
	barge.is_held = menu.is_open() or leaving and _gone_for < 0.0
	if menu.is_open():
		run_the_menu(input)
	elif leaving:
		_sail_off(input, delta)
	elif not fx.is_busy():
		_play(input, delta)
	elif not fx.is_shut():
		barge.drive(0.0, OPENS_AT, delta)
	_look(input, delta)
	_pass_the_night(delta)
	if not (menu.is_open() or leaving):
		_listen_for_still_water()
	_move_the_city()
	_flash_the_buoy()
	_ring_the_bell(delta)
	deck.light_up(_aside)
	_play_the_music(delta)
	hud.show_hold(night)
	hud.hold.visible = not is_full_screen() and night.stage != HaulNight.Stage.HOME
	hud.prompts.visible = not (menu.is_open() or leaving)
	_mark_the_buoy()

func _play(input: WardInput, delta: float) -> void:
	if input.just_pressed("pause"):
		open_menu(pause_menu())
		return
	_waits_for_release = _waits_for_release and input.act_down
	if night.stage == HaulNight.Stage.SAILING:
		barge.drive(input.rudder(), input.throttle(), delta)
	else:
		barge.velocity = barge.velocity.move_toward(Vector3.ZERO, 2.0 * delta)
		barge.position += barge.velocity * delta
	match night.stage:
		HaulNight.Stage.SAILING:
			_sail_on()
		HaulNight.Stage.HAULING:
			if input.just_pressed("next_target"):
				wants_full = not wants_full
				Audio.play_cue("ui_select")
			if not drop.is_down() and input.act_pressed:
				drop.skip()
				_waits_for_release = true
				_reach_the_bed()
			else:
				_haul(delta, drop.is_down() and _is_lifting(input))
		HaulNight.Stage.UP:
			_look_it_over(delta)
	_offer()

func is_full_screen() -> bool:
	return night.stage == HaulNight.Stage.HAULING and wants_full and drop.is_wet() and _aside > 0.9

# The right stick sweeps the lamp, and the camera follows it half as far
func _look(input: WardInput, delta: float) -> void:
	var to_console := night.stage in [HaulNight.Stage.HAULING, HaulNight.Stage.UP]
	var push := Vector2.ZERO if to_console or menu.is_open() else input.look()
	_aside = lerpf(_aside, 1.0 if to_console else 0.0, 1.0 - exp(-GOES_OVER * delta))
	lamp = clampf(lamp - push.x * LAMP_TURNS * delta, -LAMP_SWING, LAMP_SWING)
	var way := barge.heading + lamp
	look.beam_way = Vector2(-sin(way), -cos(way))
	if _round < 1.0:
		_come_round(input, delta)
	else:
		rig.swing = lerp_angle(rig.swing, lamp * 0.5, 1.0 - exp(-4.0 * delta))
	rig.camera.global_transform = _sail_view
	rig.look(Vector2(0.0, -push.y if settings.invert_y else push.y), CameraRig.Shot.SAIL, delta)
	rig.update(delta, CameraRig.Shot.SAIL)
	_sail_view = rig.camera.global_transform
	deck.ease_to(to_console and night.current.haul.hooked, night.stage == HaulNight.Stage.UP or night.stage == HaulNight.Stage.HAULING and not drop.is_wet(), delta)
	if _aside > 0.002:
		rig.camera.global_transform = _sail_view.interpolate_with(deck.camera_at(), smoothstep(0.0, 1.0, _aside))

	if _gone_for >= 0.0:
		rig.camera.global_transform = _left_from.interpolate_with(_watching_her_go(), smoothstep(0.0, 1.2, _gone_for))

# --- Coming and going ---

# She's already under way as the night opens, and yours to steer
func _run_in() -> void:
	barge.velocity = barge.forward() * RUNS_IN
	barge.power = OPENS_AT
	_round = 0.0
	rig.swing = FROM_THE_BOW
	rig.tilt = LOOKS_DOWN
	_sail_view = rig.target(CameraRig.Shot.SAIL)
	rig.camera.global_transform = _sail_view

# Straight to sailing, for anything that puts her somewhere itself
func settle_astern() -> void:
	_round = 1.0
	barge.velocity = Vector3.ZERO
	rig.swing = 0.0
	rig.tilt = 0.0

# Touching anything hurries the camera round
func _come_round(input: WardInput, delta: float) -> void:
	var is_steering := input.act_down or absf(input.rudder()) > 0.1 or absf(input.throttle()) > 0.1 or input.look() != Vector2.ZERO
	if not fx.is_shut():
		_round = minf(_round + delta / COMES_ROUND * (3.0 if is_steering else 1.0), 1.0)
	var left := 1.0 - smoothstep(0.0, 1.0, _round)
	rig.swing = FROM_THE_BOW * left
	rig.tilt = LOOKS_DOWN * left

func _sail_off(input: WardInput, delta: float) -> void:
	if _gone_for < 0.0:
		barge.drive(0.0, 0.0, delta)
		return
	_gone_for += delta
	if input.act_pressed or input.just_pressed("back") or input.just_pressed("pause"):
		_gone_for = maxf(_gone_for, SAILS_OFF)
	var home := NightMap.HOME - barge.at()
	barge.drive(clampf(-angle_difference(barge.heading, atan2(-home.x, -home.y)) * 1.5, -1.0, 1.0), 1.0, delta)

func _watching_her_go() -> Transform3D:
	return Transform3D(Basis.looking_at(barge.position + Vector3(0, 2.5, 0) - _left_from.origin), _left_from.origin)

# Dusk to dark on the way out, and day breaks on the way home. It follows the trip, not a clock.
func _pass_the_night(delta: float) -> void:
	var was_homeward := night.is_homeward
	night.sail_to(barge.at())
	if night.is_homeward and not was_homeward:
		hud.say("Homeward. Make for the flashing green buoy.")
	var due := lerpf(DUSK, NIGHT, night.darkness())
	if night.is_homeward:
		due = lerpf(SMALL_HOURS, DAWN, clampf(night.daybreak() / DAWN_BY, 0.0, 1.0))
	hour = move_toward(hour, maxf(hour, due), (NIGHT_PASSES if night.is_homeward and hour < SMALL_HOURS else LIGHT_CHANGES) * delta)
	_show_the_night()

# Home leaves its lamps on till the sky is light
func _show_the_night() -> void:
	look.hour = fposmod(hour, 24.0)
	look.lamps_held = lerpf(0.95, 0.36, smoothstep(LAMPS_OUT.x, LAMPS_OUT.y, hour)) if hour > NIGHT else -1.0

func _start_the_music() -> void:
	Music.stop()
	Music.held = false
	music = NightMusic.new(rng.seed)
	Music.play(music.piece)

func _play_the_music(delta: float) -> void:
	Music.held = barge.is_held
	if Music.held:
		return
	var was := music.piece
	var now := music.step(night, delta)
	if now == "homeward_end" and now != was:
		Music.play_on_the_beat(now, NightMusic.BEAT)
	elif now != was:
		Music.play(now, NightMusic.RISES.get(now, 0.0), NightMusic.falls_in(was), music.layers(night))
	Music.hush_db = music.hush_db(night, barge.at())
	Music.mix(music.layers(night), music.pitches(night))

# Homeward's last bar rings on into the morning. Nothing else outlasts the night
func _exit_tree() -> void:
	if music.piece == "homeward_end":
		Music.forget()
	else:
		Music.stop(0.0 if Music.held else NightMusic.FALLS_OTHERWISE)
	Music.held = false
	Music.hush_db = 0.0
	Music.hush_db = 0.0

func _move_the_city() -> void:
	for i in _trams.size():
		var x := fposmod(look.time * (-12.0 if i == 1 else 14.0) + i * 340.0, TRAM_TRACK) - TRAM_TRACK / 2.0
		_trams[i].position = Vector3(x, 33.8, -256.9 if i == 1 else -255.1)
	_airship.position = Vector3(-160.0 + 60.0 * sin(look.time * 0.021), 104.0 + 2.0 * sin(look.time * 0.13), -300.0)

func _flash_the_buoy() -> void:
	_buoy.position = Vector3(NightMap.BUOY.x, sea.height(NightMap.BUOY), NightMap.BUOY.y)
	_buoy_lamp.position = _buoy.position
	_buoy_lamp.visible = is_flashing(look.time)

func _ring_the_bell(delta: float) -> void:
	var stroke_db := _bell.step(_buoy_lamp.visible, night.is_by_home(barge.at()), delta)
	var to := NightMap.BUOY - barge.at()
	var right := rig.camera.global_basis.x
	Audio.place_cue("buoy_bell", BuoySound.side(to, Vector2(right.x, right.z)), BuoySound.dulled_above(to.length()))
	if stroke_db > -INF and to.length() <= BuoySound.HEARD_FROM and not (menu.is_open() or leaving):
		Audio.play_cue("buoy_bell", 1.0, stroke_db + BuoySound.loud_db(to.length(), night.is_homeward))

func _mark_the_buoy() -> void:
	var is_bound_for_it := night.is_homeward and night.stage == HaulNight.Stage.SAILING and not (menu.is_open() or leaving)
	var is_heard := barge.at().distance_to(NightMap.BUOY) <= BuoySound.HEARD_FROM
	buoy_mark.follow(rig.camera, _buoy.position + Vector3.UP * NightMap.BUOY_LAMP, is_bound_for_it and is_heard, _buoy_lamp.visible)

static func is_flashing(time: float) -> bool:
	return fposmod(time, FLASH.x) < FLASH.y

func _listen_for_still_water() -> void:
	var at := barge.at()
	var hush := StillSound.hush(night, at)
	Audio.hush_the_sea(hush)
	if night.stage == HaulNight.Stage.SAILING:
		Audio.hold_cue("still_hum", hush)
	if still.goes_still(night, at):
		hud.say("The water's gone still. Something's near.")
	if still.bloops(night, at, barge.velocity.length()):
		Audio.play_cue("still_ready")

func _show_signs() -> void:
	look.still.clear()
	for it in night.lying:
		if it != night.current:
			var wide := clampf(inverse_lerp(THING_WIDTHS.x, THING_WIDTHS.y, it.thing.right - it.thing.left), 0.0, 1.0)
			var glints := it.thing.treasure != "" and Upgrades.stat(GameState.upgrades, "lamp", "tells") > 0.0
			look.still.append(Vector4(it.at.x, it.at.y, lerpf(SIGN_WIDTHS.x, SIGN_WIDTHS.y, wide), float(glints)))

# --- Between the levers and the winch ---

func _sail_on() -> void:
	if not Input.is_action_just_pressed("act"):
		return
	if night.is_by_home(barge.at()):
		_tie_up()
	elif night.can_hook(barge.at(), barge.velocity.length()):
		_go_to_the_console()

func _is_lifting(input: WardInput) -> bool:
	if not settings.winch_toggle:
		_winch_is_on = false
		return input.act_down and not _waits_for_release
	if input.act_pressed:
		_winch_is_on = not _winch_is_on
	return _winch_is_on

func _go_to_the_console() -> void:
	_needs_telling_to_stop = false
	night.begin(barge.at())
	drop = WinchDrop.new()
	deck.face.sunk = 0.0
	since = 0.0
	_waits_for_release = true
	_winch_is_on = false
	barge.at_work = true
	deck.power(true)
	deck.machine.drop()
	deck.face.watch(night.current.haul, night.results.size() + 1)
	hud.quiet()
	hud.hint("Where you hook it sets how it hangs, and it has to fit through the gaps." if GameState.is_first_night() and night.results.is_empty() else "")
	Audio.play_cue("lower_swing")
	_show_signs()

func _leave_the_console() -> void:
	barge.at_work = false
	barge.pulled = 0.0
	_stop_paying_out()
	deck.machine.drop()
	deck.fill_the_screen(false)
	deck.power(false)
	hud.clear()
	hud.hint("")
	_show_signs()

func _haul(delta: float, hold: bool) -> void:
	deck.fill_the_screen(is_full_screen())
	if Input.is_action_just_pressed("back") and night.can_leave():
		night.leave()
		_leave_the_console()
		return
	if not drop.is_down():
		_lower(delta)
		return
	deck.face.sunk = 1.0
	var haul := night.current.haul
	var move := Input.get_axis("move_left", "move_right")
	deck.machine.follow(haul, hold, move, delta)
	var event := haul.step(minf(delta, 0.05), hold, move)
	deck.face.ahead = haul.ahead()
	barge.pulled = haul.tension if haul.hooked else 0.0
	if haul.hooked:
		Haptics.hold("strain", haul.motor * 0.16 + haul.hurt * 0.5)
	_answer(event, haul)
	_sound(haul, delta)
	var gap_cue := gaps.step(haul, deck.face.ahead, delta)
	if gap_cue != "":
		Audio.play_cue(gap_cue)

func _sound(haul: SteerHaul, delta: float) -> void:
	for cue in sound.step(haul, minf(delta, 0.05)):
		Audio.play_cue(cue)
	if not sound.is_surfacing:
		Audio.stop_cue("surface_rise")
	var loops := HaulSound.loops(haul, sound.winch)
	for cue: String in loops:
		Audio.hold_cue(cue, loops[cue].x, loops[cue].y)

func _lower(delta: float) -> void:
	match drop.step(delta):
		&"paying_out":
			Audio.play_cue("lower_ratchet")
			Audio.play_cue("lower_cable")
		&"wet":
			Audio.play_cue("lower_plip")
			deck.machine.water.take_the_hook()
		&"down":
			_reach_the_bed()
	deck.face.sunk = drop.sunk()
	deck.machine.lower(drop, delta)

func _reach_the_bed() -> void:
	_stop_paying_out()
	Audio.play_cue("lower_bed")

func _stop_paying_out() -> void:
	Audio.stop_cue("lower_swing")
	Audio.stop_cue("lower_cable")

func _answer(event: StringName, haul: SteerHaul) -> void:
	for cue in HaulSound.answer(event, haul):
		Audio.play_cue(cue)
	match event:
		&"hooked":
			Haptics.play("hook", 0.6)
			hud.quiet()
			hud.hint("")
		&"free":
			Haptics.play("load_free")
			barge.knock(0.4 + haul.thing.buried)
		&"down":
			_winch_is_on = false
			hud.say("Set down. Move the hook and lift again, or leave it.")
		&"bumped":
			deck.face.dent(1.0)
			Haptics.play("load_bump")
			barge.knock(1.0)
			hud.say("Too wide for that gap. Let it down and hook it nearer one end." if haul.too_wide else "That's knocked some value off it." if haul.thing.treasure == "" else "It's tougher than it looks.")
		&"scraped":
			deck.face.dent(0.5)
			Haptics.play("load_scrape")
			barge.knock(0.3)
			hud.say("Scraped it.")
		&"landed":
			_surface(haul)
	if sound.groans(haul, deck.face.ahead):
		Audio.play_cue("gap_groan")
		hud.say("Too wide for that gap. Let it down and hook it nearer one end.")

func _on_pinged() -> void:
	if night.can_leave():
		Audio.play_cue("sonar_ping")

func _surface(haul: SteerHaul) -> void:
	night.land()
	since = 0.0
	barge.pulled = 0.35
	deck.fill_the_screen(false)
	Haptics.play("haul_land")
	hud.quiet()
	hud.hint("")
	_catch = SalvageModel.as_node(haul.thing, haul.hook, look.surface)
	deck.machine.surface(haul, _catch)

# It hangs in the lamplight while you see what it is, then goes on the foredeck
func _look_it_over(delta: float) -> void:
	deck.machine.hold_up(night.current.haul, delta)
	Audio.hold_cue("surface_drips", clampf(inverse_lerp(DRIPS.x, DRIPS.y, since), 0.0, 1.0))
	if since < CARD_AFTER:
		return
	if not hud.card.visible:
		hud.show_card(night.current.haul.thing, night.what_it_fetched())
		Audio.play_cue(HaulSound.found(night.current.thing))
	elif Input.is_action_just_pressed("act"):
		_stow()

func _stow() -> void:
	deck.machine.hand_over()
	SalvageModel.lay(_catch, STOWED_AT[_stowed], _stowed)
	_stowed += 1
	for pour in HaulSound.SURFACES:
		Audio.stop_cue(pour)
	Audio.play_cue(HaulSound.stowed(night.current.thing))
	night.stow(barge.at())
	_leave_the_console()
	hud.say("The hold's full. Make for the flashing green buoy." if night.is_full() else "Stowed. Room for %d more." % (night.hold - night.results.size()))

func _winch_prompt() -> String:
	if not settings.winch_toggle:
		return "Hold to lift"
	return "Stop the winch" if _winch_is_on else "Start the winch"

func _offer() -> void:
	var says: Array = []
	match night.stage:
		HaulNight.Stage.SAILING:
			if night.is_by_home(barge.at()):
				says.append(["A", "Head home"])
			elif night.can_hook(barge.at(), barge.velocity.length()):
				says.append(["A", "Lower the line"])
			elif _needs_telling_to_stop and not night.is_full() and night.nearest(barge.at()) != null:
				hud.say("Something's below. Ease off and stop.")
			if GameState.is_first_night() or barge.at().length() < HaulNight.HAS_LEFT:
				says.append_array([["THROTTLE", "Go"], ["ASTERN", "Slow down"], ["STICK", "Steer"]])
			says.append(["R-STICK", "Lamp"])
		HaulNight.Stage.HAULING:
			says = [["STICK", "Steer" if night.current.haul.hooked else "Move the hook"], ["A", _winch_prompt()], ["LB", "Back to the deck" if wants_full else "Fill the screen"]]
			if not drop.is_down():
				says = [["A", "Skip"]]
			if night.can_leave():
				says.append(["B", "Leave it"])
		HaulNight.Stage.UP:
			if hud.card.visible:
				says.append(["A", "Stow it"])
	hud.prompts.set_prompts(says)

# --- Home ---

# Saved before the fade, so quitting in it loses nothing
func _tie_up() -> void:
	night.tie_up()
	hud.quiet()
	hud.hint("")
	Audio.play_cue("door")
	Zone.first_morning = GameState.is_first_night() and not night.results.is_empty()
	GameState.come_home_with(night.results)
	_go_home(true)

func _go_home(slept: bool) -> void:
	leaving = true
	if slept:
		_left_from = rig.camera.global_transform
		_gone_for = 0.0
		while _gone_for < SAILS_OFF:
			await get_tree().process_frame
	await fx.go_dark()
	Zone.back_from_sea = Zone.Back.IN_THE_MORNING if slept else Zone.Back.AT_DUSK
	Ambience.thunder.clear()
	SceneSwap.to(self, Home.SCENE)

func pause_menu() -> ZoneMenu:
	return NightPauseMenu.new(self)

func close_menu_and_resume() -> void:
	super()
	_waits_for_release = true

func tell(text: String) -> void:
	hud.say(text)
