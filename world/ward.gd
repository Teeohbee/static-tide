class_name Ward
extends Zone
# The Saltlight Ward, sailed and walked: its canals (WardWorld), the moorings, fishing from the bow and the night's sites

const SPOT_RADIUS := 4.0
const LOCAL_RADIUS := 7.0
const DART_REACH := 2.5  # Metres a running fish drags the float off to its side
const FLOAT_FOLLOW := 6.0
const FLOAT_FOLLOW_BITE := 20.0  # Quick enough that a tug isn't smoothed away
const NEW_GAME_TOAST := "The Saltlight Ward, at dusk. Rain again. Sail to a fishing spot to spend the night, or call on Auntie Rui, up on the gallery under the RUI'S sign."

var docking: DockMode  # Easing into a mooring and down the gangplank, or back up it
var builder: WardWorld
var shore: Ashore  # Tied up at a mooring, the fisher on the quay or in Rui's shop
var fishing_hud: FishingHud  # The instruments beside the float while fishing from the bow
var catch_card: CatchCard  # The reveal once a catch is on deck
var feed: SubViewport  # CAM 02, the night rig's camera, rendering only while the Signal trace is open
var feed_camera: Camera3D
var _koi_on_show := false  # The ending is showing the koi, whatever the hour

func _build_place() -> void:
	builder = WardWorld.new(self)
	builder.build()
	look = builder.look
	painter = builder.painter
	walk_map = builder.walk_map
	locals = builder.locals
	barge = Barge.new()
	barge.name = "Barge"
	barge.position = WardPlaces.BARGE_START
	add_child(barge)
	barge.go_to_helm()
	shore = Ashore.new(self)
	walker = shore.walker

func _build_ui() -> void:
	super()
	fishing_hud = FishingHud.new()
	ui.add_child(fishing_hud)
	ui.move_child(fishing_hud, 0)
	catch_card = CatchCard.new()
	catch_card.fx = fx
	ui.add_child(catch_card)
	ui.move_child(catch_card, hud.get_index() + 1)
	_build_feed()

func apply_settings() -> void:
	super()
	ReelApp.easy_reel = settings.easy_reel
	builder.markers.show_outlines = settings.spot_outlines

func _build_mode_controllers() -> void:
	super()
	walking = WardWalkMode.new(self)
	docking = DockMode.new(self)
	mode_controllers.merge({
		Mode.ROAM: RoamMode.new(self),
		Mode.WALK: walking,
		Mode.FISH: FishMode.new(self),
		Mode.DOCK: docking,
		Mode.CREDITS: CreditsMode.new(self),
	})

func free_mode() -> Mode:
	return Mode.WALK if shore.is_ashore() else Mode.ROAM

func is_ashore() -> bool:
	return shore.is_ashore()

func is_indoors() -> bool:
	return shore.inside

func _begin_here() -> void:
	shore.reset()
	barge.position = WardPlaces.BARGE_START
	barge.heading = WardPlaces.BARGE_HEADING
	barge.velocity = Vector3.ZERO
	barge.can_move = true

func _settle_people() -> void:
	shore.place_rui(true)

func _run_place(_delta: float) -> void:
	shore.place_rui()

func _welcome_line() -> String:
	return NEW_GAME_TOAST

func cold_open_view(t: float) -> Transform3D:
	return ColdOpen.camera_at(t)

func hail_view() -> Transform3D:
	return ColdOpen.stall_shot(shore.rui_stall)

func _apply_time_of_day(instant := false) -> void:
	super(instant)
	builder.koi_lights.visible = _koi_on_show or (GameState.flag("koi_released") and GameState.is_night())

func _on_dialogue_finished() -> void:
	(mode_controllers[Mode.ROAM] as RoamMode).after_talk_left = RoamMode.AFTER_TALK
	super()

func open_terminal(app_id := "") -> void:
	terminal.spot = nearest_spot()
	super(app_id)

func _cut_to(shot: String) -> void:
	if shot == "seawall":
		camera.global_transform = StoryStaging.seawall_shot()  # A cut, held
	elif shot == "shrine":
		camera.global_transform = StoryStaging.shrine_shot()
		_release_the_koi()

func _end_staging() -> void:
	if not _staging.is_empty():
		_koi_on_show = false
		builder.koi_lights.visible = GameState.flag("koi_released") and GameState.is_night()
	super()

# CAM 02: a small viewport onto the same world, watching the night rig on the stern
func _build_feed() -> void:
	feed = SubViewport.new()
	feed.size = TraceView.FEED_SIZE
	feed.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(feed)
	feed_camera = Camera3D.new()
	feed_camera.fov = 50.0
	feed.add_child(feed_camera)
	look.draw_through(feed_camera)
	terminal.trace_view.feed = feed.get_texture()

# The feed renders only while the Signal trace is open, so it costs nothing the rest of the time
func _update_feed() -> void:
	var live := terminal.trace_app != null and mode == Mode.TERMINAL
	feed.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_DISABLED
	if live:
		feed_camera.global_transform = rig_camera()

# CAM 02: out over the water off the starboard quarter, looking back at the davit and down the cable into the water
func rig_camera() -> Transform3D:
	var head := barge.hull.to_global(barge.rig.head)
	var eye := barge.hull.to_global(barge.rig.head + Vector3(1.6, 0.9, 2.4))
	return Transform3D(Basis.looking_at(head + Vector3(0, -1.1, 0) - eye), eye)

# Which kind of shot fits what the player is doing right now
func camera_shot() -> CameraRig.Shot:
	if mode == Mode.TITLE:
		return CameraRig.Shot.TITLE
	if is_resting():
		return CameraRig.Shot.REST
	if shore.is_ashore():
		if shore.inside:
			return CameraRig.Shot.SHOP
		if camera_rig.talk_focus != Vector3.INF and mode in [Mode.DIALOGUE, Mode.MENU]:
			return CameraRig.Shot.TALK
		return CameraRig.Shot.FIRST_PERSON if (mode_controllers[Mode.WALK] as WalkMode).first_person else CameraRig.Shot.WALK
	if mode == Mode.FISH:
		return (mode_controllers[Mode.FISH] as FishMode).shot()
	return CameraRig.Shot.SAIL

# The tug may be lying right where the koi swim, so it's out of the picture for that shot
func _clear_the_frame(shot: String) -> void:
	barge.visible = shot != "shrine"

# The ending's shot: the shrine koi circle in the canal, glowing, and the signs come up in a wave
func _release_the_koi() -> void:
	builder.show_koi_fish()
	builder.koi_lights.visible = true
	_koi_on_show = true
	_start_dusk_wave()

func _wake_line(when: String) -> String:
	if when == "dusk":
		return "You nap in the cabin until dusk. Sail to a fishing spot to spend the night there."
	var line := "You sleep until morning. %s today." % Calendar.WEATHER_NAMES[GameState.weather()]
	if Calendar.is_festival(GameState.day):
		line = "Lantern Night! Rui pays a quarter more for fish today."
	elif Calendar.day_of_season(GameState.day) == 1 and when == "morning":
		line = "%s has come to the ward. New fish are moving in the canals." % Calendar.SEASON_NAMES[GameState.season()]
	return line

# Chooses a fishing spot for the night: the choice dusk waits for. Tonight's dive is there; the barge stays free to
# roam, and the night ends when you sleep in the cabin.
func start_night(site: String) -> void:
	Audio.play_cue("ui_select")
	var hinted := false
	await fx.cut(func() -> void:
		GameState.start_night(site)
		barge.velocity = Vector3.ZERO
		GameState.save()
		_apply_time_of_day(true)
		hinted = show_hint(Onboarding.FIRST_NIGHT)
	, "NIGHT %02d" % GameState.day, FishDb.SPOT_NAMES.get(site, site).to_upper(), 1.0)
	if not hinted:
		hud.toast("The night is yours. Dive this site from the terminal, roam the ward, then sleep in the cabin.", 5.0)

func nearest_spot() -> String:
	for spot: String in WardPlaces.SPOTS:
		if _metres_off(WardPlaces.SPOTS[spot]) < SPOT_RADIUS:
			return spot
	return ""

# Those of Rui and Hex who can be hailed from the water, wherever the barge is
func locals_to_hail() -> Array:
	return WardPlaces.LOCALS.filter(func(local: String) -> bool: return local != "rui" or not shore.rui_in_shop)

func _metres_off(p: Vector3) -> float:
	return Vector2(p.x, p.z).distance_to(Vector2(barge.position.x, barge.position.z))

# The casts in play while fishing from the bow, or null
func active_reel() -> ReelApp:
	if mode == Mode.FISH:
		return (mode_controllers[Mode.FISH] as FishMode).reel
	return null

# Deep sonar: what's biting at a spot right now
func sonar_report(spot: String) -> String:
	var known := []
	var unknown := 0
	for fish: Dictionary in FishDb.candidates(spot, GameState.hour, GameState.caught, GameState.flags,
			GameState.conditions()):
		if fish.kind != "fish":
			continue
		if GameState.caught.has(fish.id):
			known.append(fish.name)
		else:
			unknown += 1
	var text := "SONAR: " + (", ".join(known) if not known.is_empty() else "nothing you know")
	if unknown > 0:
		text += ", and %d you don't" % unknown
	return text + "."

# Fishing from the bow at the spot the barge is at (FishMode); stop_fishing puts the rod away
func start_fishing() -> void:
	Audio.play_cue("ui_select")
	barge.velocity = Vector3.ZERO  # Brought up at the spot, so the float stays where it was cast
	_set_mode(Mode.FISH)
	_move_the_fisher()

func stop_fishing() -> void:
	_set_mode(Mode.ROAM)
	_move_the_fisher()

# Between the helm and the bow, behind a blink
func _move_the_fisher() -> void:
	blink_to(func() -> void:
		if mode == Mode.FISH:
			barge.go_to_bow()
		else:
			barge.go_to_helm()
		snap_camera())

func _animate_world(delta: float) -> void:
	super(delta)
	var t := Time.get_ticks_msec() / 1000.0
	builder.ward_set.animate(look.time)
	_update_feed()
	var reel := active_reel()
	builder.markers.advance(delta, barge.position, reel.spot if reel != null else "", mode != Mode.OPEN, _koi_on_show)
	if builder.koi_lights.visible:
		builder.koi_lights.rotation.y += delta * 0.4
	# The float bobs, dips hard on a bite and darts about with the fish while reeling
	var session := reel.session if reel != null else null
	# The bite light (a better rod's float): blinking for a nibble, burning on the bite
	barge.float_signal = ""
	if session and barge.line_out:
		if session.state == FishingSession.State.BITE:
			barge.float_signal = "bite"
		elif session.state_detail == "nibble":
			barge.float_signal = "nibble"
	if session and barge.line_out and not barge.is_casting():
		var base := barge.bobber_target
		var y := sin(t * 2.5) * 0.04
		var follow := FLOAT_FOLLOW
		if session.state_detail == "nibble":
			y = -0.05 + sin(t * 40.0) * 0.015  # A fish at the bait: a small, quick dip
		match session.state:
			FishingSession.State.BITE:
				var taken := barge.swirl.float_offset()
				base += barge.basis.x * taken.x + barge.forward() * taken.z
				y = taken.y
				follow = FLOAT_FOLLOW_BITE
			FishingSession.State.REELING:
				# A running fish drags the float well off to its side; a tell only leans it
				var reach := DART_REACH if session.state_detail in ["run", "jump"] else 1.2
				var side := barge.basis.x * float(session.fish_dir) * reach
				var pull := clampf(session.distance / maxf(session.cast_distance, 1.0), 0.0, 1.2)
				base = barge.line_home().lerp(barge.bobber_target, pull) + side
				y = -0.1 + sin(t * 14.0) * 0.05 * session.tension
		var current := barge.bobber.global_position
		barge.bobber.global_position = current.lerp(Vector3(base.x, y, base.z), clampf(delta * follow, 0, 1))
