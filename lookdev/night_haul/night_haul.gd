extends "res://lookdev/night/night_sail.gd"
# Throwaway: a night's salvage. Sail out, spot still water, haul what's under it with the steering winch, and go home.
# LB swaps the sea, or fills the screen with the sonar at the console. Y swaps the signs, X starts again, Menu quits.

const LAMP_TURNS := 1.5  # Radians a second
const LAMP_SWING := 2.4
const SIGN_WIDTHS := Vector2(3.2, 6.0)  # Of still water, over the smallest thing and the biggest
const THING_WIDTHS := Vector2(0.8, 2.6)
const CARD_AFTER := 1.1  # Seconds to see it come up
const LOADS_FOR := 5.0  # Seconds after the start that don't count towards the frame times
const GOES_OVER := 3.5  # How fast the camera moves between the sail and the console, a second
# Where things are stowed, in the hull's frame
const STOWED_AT: Array[Vector3] = [Vector3(-0.5, 0.96, -1.6), Vector3(0.5, 0.98, -1.8), Vector3(0.0, 1.10, -2.7), Vector3(0.0, 1.45, -1.5)]
const STOWED_SIZE := 0.75

var deck: HaulDeck
var places: HaulPlaces
var night: HaulNight
var hud := HaulHud.new()
var rng := RandomNumberGenerator.new()
var frames := HaulFrames.new()
var lamp := 0.0  # Which way the lamp points off the bow, to port
var wants_full := false
var since := 0.0  # Seconds in this stage
var _waits_for_release := false
var _frame_began := 0
var _counts_from := 0
var _catch: Node3D
var _stowed: Array[Node3D] = []
var _aside := 0.0  # 0 following the tug to 1 at the console
var _sail_view := Transform3D.IDENTITY  # Where the sail's own camera has got to

func _init() -> void:
	look.free()
	look = HaulLook.new()
	barge.free()
	barge = HaulBarge.new()
	deck = HaulDeck.new(barge as HaulBarge, look as HaulLook)

func _ready() -> void:
	rng.randomize()
	places = HaulPlaces.new(map)
	add_child(hud)
	super()
	add_child(deck)
	deck.power(false)
	deck.face.pinged.connect(_on_pinged)
	rig.camera.near = 0.1
	var pilot := HaulPilot.asked_for(self)
	if pilot != null:
		add_child(pilot)

func _pilot() -> NightPilot:
	return null

func haul_look() -> HaulLook:
	return look as HaulLook

func haul_barge() -> HaulBarge:
	return barge as HaulBarge

func at() -> Vector2:
	return Vector2(barge.position.x, barge.position.z)

func speed() -> float:
	return barge.velocity.length()

func cast_off() -> void:
	super()
	_sail_view = rig.camera.global_transform
	night = HaulNight.new(rng, places.deal(rng, HaulNight.THINGS))
	for node in _stowed:
		node.queue_free()
	_stowed.clear()
	_leave_the_console()
	lamp = 0.0
	_aside = 0.0
	hud.clear()
	hud.hint("Look for still water. Something's under it.")
	_show_signs()

# Dusk to dark on the way out, and day breaks on the way home
func _pass_the_night(delta: float) -> void:
	var was_homeward := night.is_homeward
	night.sail_to(at())
	if night.is_homeward and not was_homeward:
		hud.say("Homeward. Make for the lights under the red sign.")
	var due := lerpf(SMALL_HOURS, DAWN, clampf(night.daybreak() / DAWN_BY, 0.0, 1.0)) if night.is_homeward else lerpf(DUSK, NIGHT, night.darkness())
	hour = move_toward(hour, maxf(hour, due), (NIGHT_PASSES if night.is_homeward and hour < SMALL_HOURS else LIGHT_CHANGES) * delta)
	_show_the_night()

func _show_signs() -> void:
	haul_look().still.clear()
	for it in night.lying:
		if it != night.current:
			var wide := clampf(inverse_lerp(THING_WIDTHS.x, THING_WIDTHS.y, it.thing.right - it.thing.left), 0.0, 1.0)
			haul_look().still.append(Vector3(it.at.x, it.at.y, lerpf(SIGN_WIDTHS.x, SIGN_WIDTHS.y, wide)))

# --- Each frame ---

func _exit_tree() -> void:
	frames.save()

func _time_the_frame() -> void:
	var now := Time.get_ticks_usec()
	if _counts_from == 0:
		_counts_from = now + int(LOADS_FOR * 1e6)
	if now > _counts_from and night.stage != HaulNight.Stage.HOME:
		frames.add("sailing" if _is_sailing() else ("full sonar" if is_full_screen() else "hauling"), (now - _frame_began) / 1000.0)
	_frame_began = now

func _process(delta: float) -> void:
	_time_the_frame()
	since += delta
	super(delta)
	var act := Input.is_action_pressed("act")
	_waits_for_release = _waits_for_release and act
	match night.stage:
		HaulNight.Stage.SAILING:
			_sail_on()
		HaulNight.Stage.HAULING:
			_haul(delta, act and not _waits_for_release)
		HaulNight.Stage.UP:
			_look_it_over(delta)
		HaulNight.Stage.HOME:
			if since > CARD_AFTER and Input.is_action_just_pressed("act"):
				cast_off()
	haul_look().at_work = _aside
	hud.show_hold(night)
	hud.hold.visible = not is_full_screen() and night.stage != HaulNight.Stage.HOME
	_offer()

func is_full_screen() -> bool:
	return night.stage == HaulNight.Stage.HAULING and wants_full and _aside > 0.9

func _is_sailing() -> bool:
	return night.stage == HaulNight.Stage.SAILING

func _drive(input: WardInput, delta: float) -> void:
	if _is_sailing():
		super(input, delta)
	else:
		barge.velocity = barge.velocity.move_toward(Vector3.ZERO, 2.0 * delta)
		barge.position += barge.velocity * delta

# At sea the right stick sweeps the lamp, and the camera follows it half as far
func _look(push: Vector2, delta: float) -> void:
	var to_console := night.stage in [HaulNight.Stage.HAULING, HaulNight.Stage.UP]
	_aside = lerpf(_aside, 1.0 if to_console else 0.0, 1.0 - exp(-GOES_OVER * delta))
	if to_console:
		push = Vector2.ZERO
	lamp = clampf(lamp - push.x * LAMP_TURNS * delta, -LAMP_SWING, LAMP_SWING)
	var way := barge.heading + lamp
	haul_look().beam_way = Vector2(-sin(way), -cos(way))
	rig.swing = lerp_angle(rig.swing, lamp * 0.5, 1.0 - exp(-4.0 * delta))
	rig.camera.global_transform = _sail_view
	super(Vector2(0.0, push.y), delta)
	_sail_view = rig.camera.global_transform
	deck.ease_to(to_console and night.current.haul.hooked, night.stage == HaulNight.Stage.UP, delta)
	if _aside > 0.002:
		rig.camera.global_transform = _sail_view.interpolate_with(deck.camera_at(), smoothstep(0.0, 1.0, _aside))

func _switches(input: WardInput) -> void:
	if input.just_pressed("next_target"):
		if _is_sailing():
			weather.turn_to("swell" if weather.name == "calm" else "calm")
			hud.say("A light swell" if weather.name == "swell" else "Calm water")
		elif night.stage == HaulNight.Stage.HAULING:
			wants_full = not wants_full
			Audio.play_cue("ui_select")
	if input.just_pressed("fish_log") and _is_sailing():
		haul_look().signs = (HaulLook.Signs.LAMP_ONLY if haul_look().signs == HaulLook.Signs.FROM_AFAR else HaulLook.Signs.FROM_AFAR)
		hud.say(HaulLook.NAMES[haul_look().signs])
	if input.just_pressed("rest"):
		cast_off()

# --- Between the tiller and the console ---

func _sail_on() -> void:
	if not Input.is_action_just_pressed("act"):
		return
	if night.can_tie_up(at(), speed()):
		_tie_up()
	elif night.can_hook(at(), speed()):
		_go_to_the_console()

func _tie_up() -> void:
	night.tie_up()
	since = 0.0
	hud.quiet()
	hud.hint("")
	hud.show_night(night)
	Audio.play_cue("door")

func _go_to_the_console() -> void:
	night.begin(at())
	since = 0.0
	_waits_for_release = true
	haul_barge().at_work = true
	deck.power(true)
	deck.machine.drop()
	deck.face.watch(night.current.haul, night.results.size() + 1)
	hud.quiet()
	hud.hint("Where you hook it sets how it hangs, and it has to fit through the gaps." if night.results.is_empty() else "")
	Audio.play_cue("line_zing")
	_show_signs()

func _leave_the_console() -> void:
	haul_barge().at_work = false
	haul_barge().pulled = 0.0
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
	var haul := night.current.haul
	var move := Input.get_axis("move_left", "move_right")
	deck.machine.follow(haul, hold, move, delta)
	var event := haul.step(minf(delta, 0.05), hold, move)
	haul_barge().pulled = haul.tension if haul.hooked else 0.0
	if haul.hooked:
		Audio.reel_winch(haul.motor * 0.8, haul.hurt * 0.6)
		Audio.strain_cable(clampf(haul.tension * 0.7 + haul.hurt * 0.3, 0.0, 1.0))
		Haptics.hold("strain", haul.motor * 0.16 + haul.hurt * 0.5)
	_answer(event, haul)

func _answer(event: StringName, haul: SteerHaul) -> void:
	match event:
		&"hooked":
			Audio.play_cue("hook_thunk")
			Haptics.play("hook", 0.6)
			hud.quiet()
			hud.hint("")
		&"free":
			Audio.play_cue("hull_bump")
			Haptics.play("load_free")
			haul_barge().knock(0.4 + haul.thing.buried)
		&"down":
			Audio.play_cue("hull_bump", 0.7, -5.0)
			hud.say("Set down. Move the hook and lift again, or leave it.")
		&"bumped":
			deck.face.dent(1.0)
			Audio.play_cue("line_hit")
			Audio.play_cue("hull_bump")
			Haptics.play("load_bump")
			haul_barge().knock(1.0)
			hud.say("Too wide for that gap. Let it down and hook it nearer one end." if haul.too_wide else "That's knocked some value off it.")
		&"scraped":
			deck.face.dent(0.5)
			Audio.play_cue("load_scrape")
			Haptics.play("load_scrape")
			haul_barge().knock(0.3)
			hud.say("Scraped it.")
		&"landed":
			_surface(haul)

func _on_pinged() -> void:
	if night.can_leave():
		Audio.play_cue("sonar_ping")

func _surface(haul: SteerHaul) -> void:
	night.land()
	since = 0.0
	haul_barge().pulled = 0.35
	deck.fill_the_screen(false)
	Audio.play_cue("land_splash")
	Haptics.play("haul_land")
	hud.quiet()
	hud.hint("")
	_catch = Node3D.new()
	HaulDeck.place(SalvageModel.of(haul.thing, haul.hook), _catch, look.surface)
	deck.machine.surface(haul, _catch)

# It hangs in the lamplight while you see what it is, then goes on the foredeck
func _look_it_over(delta: float) -> void:
	var haul := night.current.haul
	deck.machine.hold_up(haul, delta)
	if since < CARD_AFTER:
		return
	if not hud.card.visible:
		hud.show_card(haul.thing, night.what_it_fetched())
		Audio.play_cue("sell")
	elif Input.is_action_just_pressed("act"):
		_stow()

func _stow() -> void:
	deck.machine.hand_over()
	_stowed.append(_catch)
	var piece := _catch.get_child(0) as MeshInstance3D
	var box := piece.transform * piece.mesh.get_aabb()
	var turned := Basis(Vector3.UP, PI / 2.0 + 0.3 * _stowed.size()).scaled(Vector3.ONE * STOWED_SIZE)
	_catch.transform = Transform3D(turned, STOWED_AT[_stowed.size() - 1] - turned * Vector3(box.get_center().x, box.position.y, box.get_center().z))
	Audio.play_cue("fish_flop")
	night.stow(at())
	_leave_the_console()
	hud.say("The hold's full. Home is the lights under the red sign." if night.is_full() else "Stowed. Room for %d more." % (HaulNight.HOLD - night.results.size()))

func _offer() -> void:
	var says: Array = []
	match night.stage:
		HaulNight.Stage.SAILING:
			if night.can_tie_up(at(), speed()):
				says.append(["A", "Tie up"])
			elif night.is_by_home(at()):
				hud.say("Ease off to tie up.")
			elif night.can_hook(at(), speed()):
				says.append(["A", "Lower the line"])
			elif not night.is_full() and night.nearest(at()) != null:
				hud.say("Something's below. Ease off and stop.")
			says.append_array([["R-STICK", "Lamp"], ["LB", "Calm" if weather.name == "swell" else "Swell"], ["Y", "Signs"]])
		HaulNight.Stage.HAULING:
			says = [["STICK", "Steer" if night.current.haul.hooked else "Move the hook"], ["A", "Hold to lift"], ["LB", "Back to the deck" if wants_full else "Fill the screen"]]
			if night.can_leave():
				says.append(["B", "Leave it"])
		HaulNight.Stage.UP:
			if hud.card.visible:
				says.append(["A", "Stow it"])
		HaulNight.Stage.HOME:
			says = [["A", "Cast off again"], ["MENU", "Quit"]]
	hud.prompts.set_prompts(says)
