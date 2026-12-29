class_name HomePad
extends RefCounted
# A simulated player at Home, by pad alone: gives things back, trades with Hex, has a chat and casts off

const WORDS_A_SECOND := 3.3
const LOOKS_OVER := 0.8  # Seconds before a first press on anything new
const STEP := 0.25
const CLOSER := 0.35  # Metres inside something's reach before stopping
const CHATS := 2  # A visit, past what's needed
const LOST_AFTER := 20.0  # Seconds on one walk

var log: PlayLog
var doing := "home"
var pad := Pad.new()
var _heard_missing := {}  # Neighbours who've said what they lost
var _asked: Array[String] = []  # This visit
var _chatted := 0
var _been_to_hex := false
var _been_shopping := false
var _way: Array[Vector2] = []
var _bound_for := ""
var _walking_for := 0.0
var _reads_for := 0.0
var _reading := ""
var _chats_from := 0

func _init(play_log: PlayLog) -> void:
	log = play_log

func arrive() -> void:
	_asked.clear()
	_chatted = 0
	_been_to_hex = false
	_been_shopping = false
	_set_off_for("")

func let_go() -> void:
	pad.let_go()

func play(home: Home, delta: float) -> void:
	pad.tick(delta)
	doing = "wait"
	if home.fx.is_busy():
		pad.push(0.0, 0.0)
		return
	if home.mode != Zone.Mode.WALK:
		pad.push(0.0, 0.0)
	match home.mode:
		Zone.Mode.TITLE:
			doing = "menu"
			_start(home, delta)
		Zone.Mode.DIALOGUE:
			doing = "read"
			_read(home, delta)
		Zone.Mode.MENU:
			doing = "menu"
			_choose(home, delta)
		Zone.Mode.WALK:
			doing = "walk"
			_walk(home, delta)

# Waits as long as it takes to read this, then taps
func _tap_after(what: String, action: String, words: int, delta: float) -> bool:
	if what != _reading:
		_reading = what
		_reads_for = LOOKS_OVER + words / WORDS_A_SECOND
	_reads_for -= delta
	return _reads_for <= 0.0 and pad.tap(action)

func _start(home: Home, delta: float) -> void:
	var title := home.title
	if not title.pressed_start:
		_tap_after("title", "act", 0, delta)
		return
	var ids := title.options.map(func(row: Dictionary) -> String: return row.id)
	var wanted := maxi(maxi(ids.find("continue"), ids.find("never_mind")), 0)
	_pick(title.selected, wanted, "title rows", 0, delta)

func _pick(selected: int, wanted: int, what: String, words: int, delta: float) -> void:
	if selected == wanted:
		_tap_after(what + str(wanted), "act", words, delta)
	elif _reads_for <= 0.0 or _tap_after(what, "", words, delta):
		pad.tap("move_down" if wanted > selected else "move_up")

func _read(home: Home, delta: float) -> void:
	var box := home.dialogue
	if box.index >= box.lines.size():
		return
	var line: Dictionary = box.lines[box.index]
	for id: String in RooftopPlan.PEOPLE:
		if line.text in HomeTalk.data().people[id].misses:
			_heard_missing[id] = true
	_tap_after(line.text, "act", String(line.text).split(" ").size(), delta)

# --- Menus ---

func _choose(home: Home, delta: float) -> void:
	var rows := home.menu.options
	var wanted := _wanted(home.current_menu, rows)
	if wanted == "":
		_tap_after("back out", "back", 0, delta)
		return
	var words := 0
	for row: Dictionary in rows:
		words += String(row.text).split(" ").size()
	_pick(home.menu.selected, rows.find_custom(func(row: Dictionary) -> bool: return row.id == wanted), home.menu.title_label.text, words, delta)

func _wanted(menu: ZoneMenu, rows: Array) -> String:
	var ids := rows.map(func(row: Dictionary) -> String: return row.id)
	if menu is HomeStallMenu:
		for id: String in ids:
			if id == "sell_haul" or id.begins_with("mend:"):
				return id
		_been_to_hex = true
		return "work" if _cheapest(Upgrades.offers(GameState.upgrades, "hex", GameState.credits)) != "" else "leave"
	if menu is ShopMenu:
		_been_shopping = _been_shopping or (menu as ShopMenu).shop == "catalogue"
		var buy := _cheapest(rows)
		return buy if buy != "" else "back"
	if menu is TugMenu:
		return "haul" if _is_ready_to_go() else "close"
	return "resume" if "resume" in ids else ""

static func _cheapest(rows: Array) -> String:
	var best := ""
	var least := INF
	for row: Dictionary in rows:
		if String(row.id).begins_with("buy:") and row.get("enabled", true) and float(row.value) < least:
			least = float(row.value)
			best = row.id
	return best

# --- On foot ---

func _is_ready_to_go() -> bool:
	return _errand() == "tug"

func _errand() -> String:
	var lost := Treasures.aboard(GameState.treasures, Treasures.ITEM)
	for it: Dictionary in lost:
		if _heard_missing.has(it.owner) and it.owner not in _asked:
			return it.owner
	if not lost.is_empty():
		for id: String in RooftopPlan.PEOPLE:
			if id not in _asked and id != "hex":
				return id
		if "hex" not in _asked:
			return "hex"
	if not _been_to_hex and (not GameState.haul.is_empty() or not Treasures.aboard(GameState.treasures, Treasures.SIGN).is_empty()):
		return "hex"
	if _chatted < CHATS:
		var ids := RooftopPlan.PEOPLE.keys().filter(func(id: String) -> bool: return id != "hex" and id not in _asked)
		if not ids.is_empty():
			return ids[_chats_from % ids.size()]
	if not _been_shopping and _cheapest(Upgrades.offers(GameState.upgrades, "catalogue", GameState.credits)) != "":
		return "kiosk"
	return "tug"

func _set_off_for(id: String) -> void:
	_bound_for = id
	_walking_for = 0.0
	_way.clear()

func _walk(home: Home, delta: float) -> void:
	if home.walking.first_person:
		pad.tap("first_person")
		return
	var to := _errand()
	if to != _bound_for:
		_set_off_for(to)
		_way = way_to(home, to)
		if _way.is_empty():
			log.note("no_way", {"to": to, "from": str(home.walker.position)})
	_walking_for += delta
	if _walking_for > LOST_AFTER:
		log.note("lost", {"to": to, "from": str(home.walker.position)})
		_set_off_for("")
		home.walking.picker.clear()
		return
	var here := Vector2(home.walker.position.x, home.walker.position.z)
	while not _way.is_empty() and here.distance_to(_way[0]) < STEP:
		_way.pop_front()
	if not _way.is_empty():
		var stick := (_way[0] - here).normalized().rotated(home.camera_rig.yaw)
		pad.push(stick.x, stick.y)
		return
	pad.push(0.0, 0.0)
	var picker := home.walking.picker
	if picker.current != to:
		pad.tap("next_target")
	elif _tap_after("at " + to, "act", 0, delta) and to not in ["tug", "kiosk"]:
		_asked.append(to)
		_reading = ""
		if to != "hex":
			_chatted += 1
			_chats_from += 1
		_set_off_for("")

# Steps on foot to where A would reach it, or none if there's no way
static func way_to(home: Home, id: String) -> Array[Vector2]:
	var offers := {}
	for found: String in RooftopPlan.PEOPLE:
		offers[found] = [RooftopPlan.PEOPLE[found][0], HomeWalkMode.OVER_A_COUNTER if found in HomeWalkMode.STALLS else WalkMode.TALK_RADIUS]
	offers["tug"] = [RooftopPlan.GANGPLANK, HomeWalkMode.BY_THE_GANGPLANK]
	offers["kiosk"] = [RooftopPlan.KIOSK_FRONT, HomeWalkMode.AT_THE_KIOSK]
	var goal: Vector3 = offers[id][0]
	var reach: float = offers[id][1] - CLOSER
	var map := home.walk_map
	var was_near := map.near_y
	var start := home.walker.position
	var before := {_cell(start): _cell(start)}
	var points := {_cell(start): start}
	var edge: Array[Vector3i] = [_cell(start)]
	var end := Vector3i.MAX
	while not edge.is_empty():
		var cell: Vector3i = edge.pop_front()
		var at: Vector3 = points[cell]
		if absf(at.y - goal.y) < RooftopDecks.STEP_UP and Vector2(at.x, at.z).distance_to(Vector2(goal.x, goal.z)) < reach:
			end = cell
			break
		for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var p := Vector2(at.x, at.z) + way * STEP
			map.near_y = at.y
			if not map.can_stand(p, Walker.RADIUS + 0.05) and cell != _cell(start):
				continue
			var there := Vector3(p.x, map.floor_at(p), p.y)
			if not before.has(_cell(there)):
				before[_cell(there)] = cell
				points[_cell(there)] = there
				edge.append(_cell(there))
	map.near_y = was_near
	var steps: Array[Vector2] = []
	while end != Vector3i.MAX and before[end] != end:
		steps.push_front(Vector2(points[end].x, points[end].z))
		end = before[end]
	if steps.is_empty() and end != Vector3i.MAX:
		steps.append(Vector2(start.x, start.z))
	return steps

static func _cell(at: Vector3) -> Vector3i:
	return Vector3i(roundi(at.x / STEP), roundi(at.y), roundi(at.z / STEP))
