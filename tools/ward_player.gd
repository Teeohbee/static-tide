class_name WardPlayer
extends Node
# Plays the campaign through the real ward with pressed actions only: title, sailing, walking, menus, the terminal,
# hauls and casts. CampaignPlayer decides where to go and what to buy; this gets there, and only presses A when the
# prompt bar offers what it came for. tools/ward_campaign.gd runs it.

signal said(line: String)  # Each beat as it's reached

const FPS := 60
const NEAR_WAYPOINT := 2.5
const NEAR_TARGET := 0.6
const SLOW_FROM := 4.0  # Metres from the target, easing off the stick
const SAIL_SECONDS := 15.0  # Between two turns
const SAIL_ATTEMPTS := 6
const WALK_SECONDS := 5.0  # Between two steps of the way
const PATIENCE := 15.0  # Seconds to wait for anything the game does by itself
const MOST_PRESSES := 600
const MOST_ERRANDS := 25  # In one stretch of day or night
const CHARGE_FRAMES := 35
const RELAY_ROW := 1  # TerminalScreen.APPS
const RING_OFFSETS := [Vector3.ZERO, Vector3(3, 0, 0), Vector3(0, 0, 3), Vector3(-3, 0, 0), Vector3(0, 0, -3)]

var ward: Ward
var brain: CampaignPlayer
var fish_a_day := 3
var quit_every := 2  # Nights between going to the title and continuing
var nights: Array[Dictionary] = []  # {day, site, seconds, hauls, clean}
var catches := 0
var problems: Array[String] = []
var notes: Array[String] = []  # Odd but not in the way, like a ring whose middle offers something else
var frames_played := 0

## From the title, until this many nights are done or the story is
func play(most_nights: int) -> void:
	await _start_from_the_title()
	while _well() and not brain.finished() and nights.size() < most_nights:
		var began := frames_played
		await _run_errands()
		if _well() and GameState.phase() == Clock.Phase.DAY:
			await _fish_the_day()
			await _run_errands()
			if _well() and GameState.phase() == Clock.Phase.DAY:
				await _rest()
		if _well() and not brain.finished():
			await _spend_the_night(began)
		if _well() and not brain.finished() and nights.size() % quit_every == 0:
			await _quit_and_continue()
	_let_go()

func _say(what: String) -> void:
	said.emit("%7.1f s  day %2d %05.2f  %5d CR  %s" % [float(frames_played) / FPS, GameState.day, GameState.hour, GameState.credits, what])

# --- The pad ---

func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
		frames_played += 1

func _press(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)

func _hold(action: String, down: bool, strength := 1.0) -> void:
	if down:
		Input.action_press(action, strength)
	elif Input.is_action_pressed(action):
		Input.action_release(action)

func _stick(tilt: Vector2) -> void:
	_hold("move_left", tilt.x < -0.05, -tilt.x)
	_hold("move_right", tilt.x > 0.05, tilt.x)
	_hold("move_up", tilt.y < -0.05, -tilt.y)
	_hold("move_down", tilt.y > 0.05, tilt.y)

# The way to go on the water, as rudder and throttle
func _helm(way: Vector2) -> void:
	var controls := Helmsman.helm(ward.barge, way)
	_hold("move_left", controls.x < 0.0, -controls.x)
	_hold("move_right", controls.x > 0.0, controls.x)
	_hold("throttle", controls.y > 0.0, controls.y)
	_hold("astern", controls.y < 0.0, -controls.y)

func _let_go() -> void:
	_stick(Vector2.ZERO)
	_helm(Vector2.ZERO)
	_hold("act", false)
	_hold("reel", false)

func _well() -> bool:
	return problems.is_empty()

func _fail(what: String) -> void:
	_let_go()
	problems.append("day %d %05.2f, %s at %s, A offers '%s': %s" % [GameState.day, GameState.hour, Ward.Mode.keys()[ward.mode],
		ward.barge.position.snapped(Vector3.ONE * 0.1), _offered(), what])

func _until(condition: Callable, what: String, seconds := PATIENCE) -> bool:
	for frame in int(seconds * FPS):
		if condition.call():
			return true
		await _frames(1)
	_fail("waited %d s for %s" % [seconds, what])
	return false

# What the prompt bar says A does, or ""
func _offered() -> String:
	if ward.fx.is_busy() or not ward.hud.visible:
		return ""
	for prompt: Array in ward.hud.prompt_bar.prompts:
		if prompt[0] == "A":
			return prompt[1]
	return ""

# Presses the next-target button until A offers this, as a player with several things in reach would
func _pick(offer: String) -> bool:
	for press in TargetPicker.MOST_OFFERS:
		if _offered() == offer:
			return true
		if not ward.hud.prompt_bar.prompts.any(func(prompt: Array) -> bool: return prompt[0] == "LB"):
			return false
		await _press("next_target")
	return _offered() == offer

# Reads through whatever is being said, shown or rolled, until there's something to do
func _listen() -> void:
	for press in MOST_PRESSES:
		if ward.fx.is_busy():
			await _frames(1)
		elif ward.mode in [Ward.Mode.DIALOGUE, Ward.Mode.HINT]:
			await _press("act")
		elif ward.mode in [Ward.Mode.OPEN, Ward.Mode.CREDITS]:
			await _frames(FPS)
			await _press("act")
		else:
			await _frames(2)  # The prompts still say what they did before the cut
			return
	_fail("the talking never ends")

# --- The title ---

func _start_from_the_title() -> void:
	if not await _until(func() -> bool: return ward.mode == Ward.Mode.TITLE and not ward.fx.is_busy(), "the title"):
		return
	await _press("act")
	await _press("act")  # The first row: Continue, or New game with no save
	if await _until(func() -> bool: return ward.mode != Ward.Mode.TITLE, "the game to start"):
		await _listen()

func _quit_and_continue() -> void:
	var before := _what_a_save_keeps()
	await _press("pause")
	await _choose("title")
	if not _well():
		return
	await _until(func() -> bool: return ward.mode == Ward.Mode.TITLE and not ward.fx.is_busy(), "the title")
	await _start_from_the_title()
	if _well() and _what_a_save_keeps() != before:
		_fail("continuing came back as %s, not %s" % [_what_a_save_keeps(), before])

# Through JSON, since a loaded save's numbers are floats
func _what_a_save_keeps() -> String:
	var kept := GameState.to_dict()
	kept.erase("hour")
	return JSON.stringify(JSON.parse_string(JSON.stringify(kept)))

# --- Getting about ---

func _barge_at() -> Vector2:
	return Vector2(ward.barge.position.x, ward.barge.position.z)

func _steer(to: Vector2, near: float, seconds: float, offer := "") -> bool:
	for frame in int(seconds * FPS):
		var away := to - _barge_at()
		if offer != "" and _offered() == offer and away.length() < Ward.LOCAL_RADIUS:  # Rings on the way offer the same things
			_helm(Vector2.ZERO)
			return true
		if away.length() < near:
			_helm(Vector2.ZERO)
			return offer == ""
		var tilt := 0.7 if offer == "" else clampf(away.length() / SLOW_FROM, 0.45, 1.0)
		_helm(away.normalized() * tilt)
		await _frames(1)
	_helm(Vector2.ZERO)
	return false

# Sails there and stops as soon as A offers this. False if it never does.
func _sail(to: Vector3, offer: String) -> bool:
	if not _well():
		return false
	if ward.mode != Ward.Mode.ROAM:
		_fail("can't sail from here")
		return false
	var target := Vector2(to.x, to.z)
	for attempt in SAIL_ATTEMPTS:
		if await _sail_round(target):
			if await _steer(target, NEAR_TARGET, SAIL_SECONDS, offer):
				return true
			if _barge_at().distance_to(target) < NEAR_TARGET:
				return await _pick(offer)
		_hold("astern", true)  # Nose against something: back off and look again
		await _frames(2 * FPS)
		_helm(Vector2.ZERO)
	_fail("never got to %s for '%s'" % [target, offer])
	return false

func _sail_round(target: Vector2) -> bool:
	for waypoint in WardRoute.by_water(_barge_at(), target):
		if not await _steer(waypoint, NEAR_WAYPOINT, SAIL_SECONDS):
			return false
	return true

func _sail_and_act(to: Vector3, offer: String) -> void:
	if await _sail(to, offer):
		await _press("act")
	elif _well():
		_fail("'%s' wasn't offered" % offer)

func _sail_to_ring(spot: String, offer: String) -> void:
	for offset: Vector3 in RING_OFFSETS:
		if await _sail(WardPlaces.SPOTS[spot] + offset, offer):
			await _press("act")
			return
		if not _well():
			return
		notes.append("day %d: %s's ring offers '%s' at %s, not '%s'" % [GameState.day, spot, _offered(), offset, offer])
	_fail("'%s' wasn't offered anywhere in %s's ring" % [offer, spot])

func _hailing(local: String) -> Vector3:
	return WardRoute.hailing_place(WardPlaces.local(local), Ward.LOCAL_RADIUS, Ward.SPOT_RADIUS)

# Walks there over the decks, taking stairs and ladders on the way, and presses A once it offers this
func _walk(to: Vector3, reach: float, offer: String) -> void:
	for step in WardRoute.on_foot(ward.builder.walk_map, ward.walker.position, to, reach):
		if not step.link.is_empty():
			_stick(Vector2.ZERO)
			if not await _until(func() -> bool: return _offered() != "", step.link.text) or not await _pick(step.link.text):
				return
			await _press("act")
			if not await _until(func() -> bool: return not ward.fx.is_busy() and ward.walker.position.distance_to(step.link.to) < 0.5, "the next floor"):
				return
			continue
		if not await _step_to(Vector2(step.at.x, step.at.z)):
			_fail("stuck walking to %s at %s" % [step.at, ward.walker.position])
			return
	_stick(Vector2.ZERO)
	if await _until(func() -> bool: return _offered() != "", "'%s' on foot" % offer):
		if await _pick(offer):
			await _press("act")
		else:
			_fail("'%s' wasn't offered on foot" % offer)

func _step_to(point: Vector2) -> bool:
	for frame in int(WALK_SECONDS * FPS):
		var away := point - Vector2(ward.walker.position.x, ward.walker.position.z)
		if away.length() < 0.2:
			return true
		_stick((away.normalized() * clampf(away.length() * 2.0, 0.4, 1.0)).rotated(ward.camera_rig.yaw))
		await _frames(1)
	return false

# --- Menus ---

func _choose(id: String) -> void:
	if not _well():
		return
	if not await _until(func() -> bool: return ward.mode == Ward.Mode.MENU and ward.menu.is_open(), "a menu with '%s'" % id):
		return
	var row := _row(id)
	if row == -1 or not ward.menu.options[row].get("enabled", true):
		_fail("the menu has no '%s' to pick in %s" % [id, ward.menu.options.map(func(option: Dictionary) -> String: return option.id)])
		return
	for press in ward.menu.options.size():
		if ward.menu.selected == row:
			break
		await _press("move_down")
	await _press("act")

func _row(id: String) -> int:
	return ward.menu.options.find_custom(func(option: Dictionary) -> bool: return option.id == id)

func _leave_menus() -> void:
	for press in MOST_PRESSES:
		if ward.mode != Ward.Mode.MENU:
			return
		await _press("back")
	_fail("the menu won't close")

func _rest() -> void:
	var asleep_from := [GameState.day, GameState.phase()]
	await _press("rest")
	await _choose("rest")
	if _well() and await _until(func() -> bool: return [GameState.day, GameState.phase()] != asleep_from, "sleep"):
		await _listen()

# --- Errands ---

func _run_errands() -> void:
	var last := ""
	for errand in MOST_ERRANDS:
		var next := _next_errand()
		if next == "" or not _well() or brain.finished():
			return
		last = next
		await call("_see_" + next)
		await _listen()
	if _well():
		_fail("the errands never settle, last '%s'" % last)

func _next_errand() -> String:
	if Story.yuki_awaits_the_letter():
		return "yuki"
	if not GameState.talked_to.has("hex") or not JobBook.ready_from("hex", GameState.jobs, GameState.flags).is_empty() \
			or _to_buy_at("hex") != "":
		return "hex"
	# At night she's in her shop, and it keeps till morning
	if not ward.shore.rui_in_shop and (not GameState.cooler.is_empty() or Story.rui_awaits_the_finale() \
			or Story.rui_awaits_the_koi() or _to_buy_at("rui") != ""):
		return "rui"
	if _relay_is_waiting() or _board_to_fill() != "" or JobBook.job_to_tell(GameState.jobs) != "":
		return "terminal"
	return ""

func _to_buy_at(shop: String) -> String:
	for id in brain.gear_wanted():
		if Upgrades.get_entry(id).shop == shop and Upgrades.can_buy(GameState.upgrades, id, GameState.credits):
			return id
	return ""

func _see_hex() -> void:
	await _sail_and_act(_hailing("hex"), "Talk to Hex")
	await _listen()
	await _shop("hex", "work")

func _see_rui() -> void:
	var ending_was_seen := GameState.flag("ending_seen")
	await _sail_and_act(_hailing("rui"), "Talk to Auntie Rui")
	await _listen()
	if GameState.flag("ending_seen") and not ending_was_seen:
		_say("the ending, and the credits")
		return  # The credits go back to the water, not her menu
	if _well() and not GameState.cooler.is_empty():
		await _choose("sell")
		await _listen()
	await _shop("rui", "gear")

func _shop(shop: String, row_id: String) -> void:
	if _well() and _to_buy_at(shop) != "":
		await _choose(row_id)
		while _well() and _to_buy_at(shop) != "":
			var id := _to_buy_at(shop)
			var had := Upgrades.level(GameState.upgrades, id)
			await _choose("buy:" + id)
			await _listen()
			if _well() and Upgrades.level(GameState.upgrades, id) != had + 1:
				_fail("paid for %s and didn't get it" % id)
			_say("bought " + String(Upgrades.current(GameState.upgrades, id).name))
	await _leave_menus()

func _see_yuki() -> void:
	await _sail_and_act(WardPlaces.DOCKS.jetty.barge, "Step ashore at " + String(WardPlaces.DOCKS.jetty.name))
	if not _well() or not await _until(func() -> bool: return ward.mode == Ward.Mode.WALK, "the quay"):
		return
	await _walk(WardPlaces.passersby().yuki[0], WalkMode.TALK_RADIUS - 0.4, "Talk to Yuki")
	await _listen()
	if not _well():
		return
	_say("Yuki has her letter")
	await _walk(WardPlaces.DOCKS.jetty.step, 0.5, "Board the barge")
	if _well():
		await _until(func() -> bool: return ward.mode == Ward.Mode.ROAM, "the deck")

# --- The terminal ---

func _relay_is_waiting() -> bool:
	return "NEW" in ward.terminal.app_rows[RELAY_ROW].text

func _board_to_fill() -> String:
	for job in ShipLog.jobs():
		if job.state == JobBook.OPEN and brain.bank_answers(job.id):
			return job.id
	return ""

func _step_aft() -> void:
	if not _well():
		return
	if _offered() == "Use the terminal":
		await _frames(FPS)  # Past the moment after a talk when A is ignored
		await _press("act")
	else:
		await _press("rest")
		await _choose("terminal")
	if _well():
		await _until(func() -> bool: return ward.mode == Ward.Mode.TERMINAL and ward.terminal_view.visible, "the terminal")

func _open_app(id: String) -> void:
	if not _well():
		return
	var index := TerminalScreen.APPS.find_custom(func(app: Dictionary) -> bool: return app.id == id)
	for press in TerminalScreen.APPS.size():
		if ward.terminal.selected == index:
			break
		await _press("move_down")
	await _press("act")
	if not ward.terminal.app_open():
		_fail("%s didn't open: %s" % [id, ward.terminal.status_label.text])

func _close_app() -> void:
	if _well():
		await _press("back")
		if ward.terminal.app_open():
			_fail("the app won't close")

# Back to the deck, and through any job told on the way
func _step_back() -> void:
	if not _well():
		return
	var telling := JobBook.job_to_tell(GameState.jobs)
	await _press("back")
	if await _until(func() -> bool: return ward.mode != Ward.Mode.TERMINAL, "the deck"):
		await _listen()
	if telling != "" and _well():
		if JobBook.state(GameState.jobs, telling) == JobBook.TOLD:
			_say("told " + telling)
		else:
			_fail("%s was solved but not told" % telling)

func _see_terminal() -> void:
	await _step_aft()
	await _work_the_terminal()
	await _step_back()

func _work_the_terminal() -> void:
	if _well() and _relay_is_waiting():
		await _answer_the_relay()
	while _well() and _board_to_fill() != "":
		await _fill_the_board(_board_to_fill())

func _answer_the_relay() -> void:
	await _open_app("relay")
	for press in MOST_PRESSES:
		if not _well():
			return
		if ward.terminal.relay_app.screen == RelayApp.Screen.NOTHING_NEW:
			await _close_app()
			return
		await _press("act")
	_fail("the call never ends")

func _fill_the_board(job_id: String) -> void:
	await _open_app("board")
	if not _well():
		return
	var app := ward.terminal.board_app
	if app.job_id != job_id:
		await _press("move_up")
		for press in MOST_PRESSES:
			if app.job_id == job_id:
				break
			await _press("move_right")
		await _press("move_down")
	for blank_index in app.board.blank_count():
		for press in MOST_PRESSES:
			if app.board.picked_word(blank_index) == app.board.blanks[blank_index].answer:
				break
			await _press("move_right")
		await _press("move_down")
	await _press("act")
	if not app.board.solved:
		_fail("%s's board didn't solve: row %d, %s" % [job_id, app.row, app.board.picked_words])
	await _close_app()

# --- The night ---

func _spend_the_night(began: int) -> void:
	var site := brain.tonights_site()
	var night := {"day": GameState.day, "site": site, "hauls": 0, "clean": 0}
	if site != "":
		await _sail_to_ring(site, "Spend the night at " + String(FishDb.SPOT_NAMES[site]))
		if _well() and await _until(func() -> bool: return GameState.night_site == site, "the night"):
			await _listen()
		if site == "canal" and GameState.flag("koi_released") and not GameState.caught.has("ghost_koi"):
			await _fish(CampaignPlayer.KOI_CASTS, func() -> bool: return GameState.caught.has("ghost_koi"))
			_say("the koi: %s" % GameState.caught.has("ghost_koi"))
		await _step_aft()
		await _dive(night)
		await _work_the_terminal()
		await _step_back()
		await _run_errands()
	night["seconds"] = float(frames_played - began) / FPS
	nights.append(night)
	_say("night at %s: %d of %d clean, %d s since morning" % [site if site != "" else "no site", night.clean, night.hauls, night.seconds])
	if _well() and not brain.finished():
		await _rest()

func _dive(night: Dictionary) -> void:
	await _open_app("trace")
	if not _well():
		return
	var app := ward.terminal.trace_app
	var memory := {}
	for frame in int(10 * PATIENCE * FPS):
		match app.screen:
			TraceApp.Screen.NIGHT_OVER:
				_hold("act", false)
				await _frames(2)
				await _close_app()
				return
			TraceApp.Screen.HAULING:
				_hold("act", HaulSim.prompt_play(app.dive.haul, memory))
				await _frames(1)
			TraceApp.Screen.SURFACING:
				_hold("act", false)
				await _frames(1)
			_:
				_hold("act", false)
				await _frames(2)
				if app.screen == TraceApp.Screen.LANDED:
					night.hauls += 1
					night.clean += int(app.last_landing.outcome == HaulSim.CLEAN)
				memory = {}
				await _press("act")
	_fail("the dive never ends")

# --- Fishing ---

# A different ring each day, so the lot get fished
func _fish_the_day() -> void:
	var spot: String = FishDb.SPOTS[GameState.day % FishDb.SPOTS.size()]
	await _sail_to_ring(spot, "Fish at " + String(FishDb.SPOT_NAMES[spot]))
	await _cast_until(fish_a_day, func() -> bool: return GameState.phase() != Clock.Phase.DAY)

func _fish(casts: int, done: Callable) -> void:
	if _offered() != "Fish at " + String(FishDb.SPOT_NAMES.canal):
		_fail("the koi can't be fished")
		return
	await _press("act")
	await _cast_until(casts, done)

func _cast_until(casts: int, done: Callable) -> void:
	if not _well() or not await _until(func() -> bool: return ward.mode == Ward.Mode.FISH and not ward.fx.is_busy(), "the rod"):
		return
	var reel := ward.active_reel()
	var over := 0
	while over < casts and not done.call() and _well():
		over += 1
		await _cast(reel)
	if not _well():
		return
	await _until(reel.can_leave, "a chance to put the rod away")
	await _press("back")
	await _until(func() -> bool: return ward.mode == Ward.Mode.ROAM and not ward.fx.is_busy(), "the helm")

func _cast(reel: ReelApp) -> void:
	await _frames(4)  # Let go first: a cast only charges on a fresh press
	Input.action_press("act")
	await _frames(CHARGE_FRAMES)
	Input.action_release("act")
	await _frames(2)
	var session := reel.session
	if session.state == FishingSession.State.CHARGING:
		_fail("the cast never went out")
		return
	for frame in int(10 * PATIENCE * FPS):
		if reel.screen == ReelApp.Screen.LANDED:
			catches += 1
			_let_go()
			await _frames(int((ReelApp.LIFT_SECONDS + ReelApp.IGNORE_PRESSES_SECONDS) * FPS) + 10)
			if reel.screen == ReelApp.Screen.LANDED:
				await _press("act")
			return
		if reel.session != session:
			_let_go()
			return  # It got away
		match session.state:
			FishingSession.State.BITE:
				await _frames(12)
				await _press("act")
			FishingSession.State.REELING:
				_stick(Vector2(-session.fish_dir if session.is_surging() else 0, 0))
				if session.tension > 0.75:
					_hold("reel", false)
				elif session.tension < 0.35:
					_hold("reel", true)
		await _frames(1)
	_fail("the cast never ends")
