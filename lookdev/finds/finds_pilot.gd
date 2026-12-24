class_name FindsPilot
extends NightPilot
# Films, photographs and plays the finds prototype.
#   --blind=<folder>  signs at random, some stills with none; the answers go in answers.json
#   --show=<folder>   the same sign at set distances, by dusk, night and dawn, near and far out
#   --night           a whole night played with pressed buttons; --sort=, --haul= and --way= pick the ideas
#   --approach        sails up to a big sign and a small one; --hour= and --where= say when and where
#   --reach           how many pixels each sign changes, by distance, light and size
#   --home=<folder>   the home screens after a few nights
#   --mash=<seed>     presses anything at all and checks nothing comes loose
#   --close           one haul, starting beside a big thing; --newcomer hooks it in the middle first

const HOURS := {"dusk": 19.4, "night": 21.8, "dawn": 29.9}
const WHERE := {"near": [[Vector2(-60, 135), 260.0], [Vector2(-35, 85), 180.0], [Vector2(-60, 110), 160.0]],
	"far": [[Vector2(-385, -15), 180.0], [Vector2(-410, 210), 100.0], [Vector2(-385, 10), 120.0]]}  # Open water for 90 m ahead
const FROM := [20.0, 30.0, 40.0, 60.0, 80.0, 110.0]

var asked := {}
var night: Node3D

static func asked_for(for_sail: Node3D) -> NightPilot:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		return null
	var pilot := FindsPilot.new()
	pilot.sail = for_sail
	pilot.night = for_sail
	for arg in args:
		var parts := arg.trim_prefix("--").split("=")
		pilot.asked[parts[0]] = parts[1] if parts.size() > 1 else ""
	pilot.measures = pilot.asked.has("fps")
	return pilot

func _ready() -> void:
	get_tree().process_frame.connect(_draw_anyway)
	print("Ready after %.1f s" % (Time.get_ticks_msec() / 1000.0))
	if asked.has("sort"):
		night.finds_look().sort = int(String(asked.sort).split(",")[0])
	if asked.has("haul"):
		night.haul_kind = int(asked.haul)
	if asked.has("way"):
		night.table.way = int(asked.way)
	night._say_which()
	if asked.has("blind"):
		_blind.call_deferred()
	elif asked.has("show"):
		_show.call_deferred()
	elif asked.has("reach"):
		_reach.call_deferred()
	elif asked.has("home"):
		_home.call_deferred()
	elif asked.has("approach"):
		_approach.call_deferred()
	elif asked.has("mash"):
		_mash.call_deferred()
	elif asked.has("close"):
		_close_up.call_deferred()
	elif asked.has("night"):
		_play.call_deferred()
	else:
		if measures:
			_size_window()
		super()

func steer(delta: float) -> void:
	if asked.has("fps") or asked.has("sail"):
		super(delta)
	else:
		night._drive(WardInput.for_frame(false, false), delta)

# A Mac stops drawing a window that's covered, and a film would show one picture over and over
func _draw_anyway() -> void:
	if DisplayServer.get_name() != "headless" and not DisplayServer.window_can_draw():
		RenderingServer.force_draw(false)

# --- Stills ---

func _pose(at: Vector2, bearing: float, hour: float) -> void:
	night.barge.position = Vector3(at.x, 0, at.y)
	night.barge.velocity = Vector3.ZERO
	night.barge.heading = -deg_to_rad(bearing)
	night.show_hour(hour)
	night._move_the_city()
	night.rig.snap(CameraRig.Shot.SAIL)
	night.lamp = deg_to_rad(-15.0)
	night.point_the_lamp()

func _snap(file: String) -> void:
	for frame in 3:
		await get_tree().process_frame
	RenderingServer.force_draw(false)
	await RenderingServer.frame_post_draw
	night.get_viewport().get_texture().get_image().save_png(file)

# The game opens fullscreen, and leaving it takes a moment on a Mac
func _size_window() -> void:
	const DECK := Vector2i(1280, 800)
	for frame in 240:
		if get_window().mode != Window.MODE_WINDOWED:
			get_window().mode = Window.MODE_WINDOWED
		elif get_window().size != DECK:
			get_window().size = DECK
		elif Vector2i(get_viewport().get_texture().get_size()) == DECK and frame > 20:
			return
		await get_tree().process_frame
	push_error("The window never reached 1280x800")

func _clear_the_water() -> void:
	await _size_window()
	night.set_process(false)
	night.hud.visible = false
	for find: Dictionary in night.spots:
		night._clear(find)
	night.spots.clear()

func _put(at: Vector2, big: bool, rng: RandomNumberGenerator) -> void:
	var find := FindsHaul.made_up(rng, big)
	find.merge({"at": at, "form": ThingsKit.FORMS[rng.randi_range(0, 3)]})
	night.spots.append(find)
	night._lay(find)

func _blind() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(asked.get("seed", "1"))
	var answers := []
	await _clear_the_water()
	for i in int(asked.get("count", "12")):
		for find: Dictionary in night.spots:
			night._clear(find)
		night.spots.clear()
		night.finds_look().sort = int(String(asked.get("sort", "1,2")).split(",")[i % String(asked.get("sort", "1,2")).split(",").size()])
		var hour: String = HOURS.keys()[rng.randi_range(0, 2)]
		var where: String = WHERE.keys()[rng.randi_range(0, 1)]
		var view: Array = WHERE[where][rng.randi_range(0, 2)]
		var bearing: float = view[1] + rng.randf_range(-6, 6)
		var at: Vector2 = view[0]
		var laid := []
		for n: int in range([0, 1, 1, 1, 2][rng.randi_range(0, 4)]):
			var off := rng.randf_range(-22.0, 22.0) if n == 0 else -signf(laid[0].off) * rng.randf_range(8.0, 22.0)
			var away := rng.randf_range(18.0, 95.0)
			var big := rng.randf() < 0.5
			var way := Vector2.from_angle(deg_to_rad(bearing + off - 90.0))
			_put(at + way * away, big, rng)
			laid.append({"off": roundi(off), "metres": roundi(away), "big": big, "at": at + way * away})
		night._show_signs()
		_pose(at, bearing, HOURS[hour])
		await _snap("%s/%02d.png" % [asked.blind, i])
		for it: Dictionary in laid:  # Where it is across the picture
			it.x = roundi(night.rig.camera.unproject_position(Vector3(it.at.x, 0, it.at.y)).x)
		answers.append({"picture": i, "sort": night.finds_look().sort, "hour": hour, "where": where, "signs": laid})
	var file := FileAccess.open("%s/answers.json" % asked.blind, FileAccess.WRITE)
	file.store_string(JSON.stringify(answers, "\t"))
	get_tree().quit()

func _show() -> void:
	await _clear_the_water()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for sort: String in String(asked.get("sort", "0,1,2,3")).split(","):
		night.finds_look().sort = int(sort)
		for hour: String in String(asked.get("hours", "dusk,night,dawn")).split(","):
			for where: String in String(asked.get("where", "near,far")).split(","):
				for metres: float in (FROM if not asked.has("at") else Array(String(asked.at).split(",")).map(func(m: String) -> float: return float(m))):
					for find: Dictionary in night.spots:
						night._clear(find)
					night.spots.clear()
					var bearing: float = WHERE[where][0][1]
					for side: float in [-1.0, 1.0]:  # Small to port, big to starboard
						var way := Vector2.from_angle(deg_to_rad(bearing + side * 15.0 - 90.0))
						_put((WHERE[where][0][0] as Vector2) + way * metres, side > 0.0, rng)
					night._show_signs()
					_pose(WHERE[where][0][0], bearing, HOURS[hour])
					await _snap("%s/%s-%s-%s-%03d.png" % [asked.show, sort, hour, where, int(metres)])
	get_tree().quit()

# --- A night with pressed buttons ---

func _hold(action: String, amount: float) -> void:
	if amount > 0.02:
		Input.action_press(action, amount)
	elif Input.is_action_pressed(action):
		Input.action_release(action)

func _steer_for(way: Vector2) -> void:
	var controls := Helmsman.helm(night.barge, way)
	_hold("move_left", -controls.x)
	_hold("move_right", controls.x)
	_hold("throttle", controls.y)
	_hold("astern", -controls.y)

func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames_go(2)
	Input.action_release(action)
	await _frames_go(2)

func _frames_go(count: int) -> void:
	for i in count:
		await get_tree().process_frame

func _where() -> Vector2:
	return Vector2(night.barge.position.x, night.barge.position.z)

# Follows the route's own bends, so it doesn't sail through roofs
func _sail_to(goal: Vector2, within: float) -> bool:
	var stuck := 0.0
	var dodge := 0.0
	var clock := 0.0
	while _where().distance_to(goal) > within or night.barge.velocity.length() > 1.0:
		var to_go := goal - _where()
		var way := to_go.normalized()
		clock += get_process_delta_time()
		for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6]:  # Round whatever's ahead
			var tried := way.rotated(turn)
			if [6.0, 12.0, 18.0].all(func(ahead: float) -> bool: return ahead > to_go.length() or night.map.clearance(_where() + tried * ahead) > 3.0):
				way = tried
				break
		if to_go.length() < within:
			_steer_for(Vector2.ZERO)
			_hold("astern", 1.0 if night.barge.velocity.dot(night.barge.forward()) > 0.6 else 0.0)
		else:
			_steer_for(way * clampf(to_go.length() / 22.0, 0.35, 1.0))
		stuck = stuck + get_process_delta_time() if night.barge.velocity.length() < 0.4 and to_go.length() > within else 0.0
		if stuck > 2.5:
			dodge = 2.0
		while dodge > 0.0:
			dodge -= get_process_delta_time()
			_steer_for(Vector2.ZERO)
			_hold("astern", 1.0)
			_hold("move_left", 0.8)
			await get_tree().process_frame
			stuck = 0.0
		if clock > 200.0:
			return false
		await get_tree().process_frame
	_steer_for(Vector2.ZERO)
	return true

func _play() -> void:
	var wanted := int(asked.get("finds", "4"))
	await _frames_go(10)
	var order: Array = night.spots.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.length() < b.at.length())
	for find: Dictionary in order:
		if night.book.aboard.size() >= wanted or not night.book.fits(find):
			continue
		if not await _sail_to(find.at, 6.0):
			print("Couldn't reach ", find.name, " at ", find.at)
			continue
		await _bring_up()
	print("Aboard: ", night.book.aboard.map(func(find: Dictionary) -> String: return find.name))
	var is_back := await _sail_to(Vector2(-10, 10), 6.0)
	await _tap("act")
	await _frames_go(60)
	if night.table.way != 1:
		await _tap("act")
	await _frames_go(60)
	if not is_back or night.doing != 3:
		print("BROKEN: never got in at home, from ", night.barge.position)
	await _tap("back")
	await _frames_go(20)
	print("Cast off again: doing %d, prompts %s, left on deck %d, things in the water %d" % [night.doing, night.hud.visible, night.stowed.size(), night.spots.size()])
	print("Seconds: ", night.seconds, " hour ", snappedf(night.look.hour, 0.1))
	get_tree().quit()

# How far off each sign shows: the same instant drawn with and without it, counting pixels whose brightness changes
func _reach() -> void:
	const SHOWS := 0.06
	await _clear_the_water()
	var look: FindsLook = night.finds_look()
	var rng := RandomNumberGenerator.new()
	for sort: String in String(asked.get("sort", "0,1,2,3")).split(","):
		look.sort = int(sort) as FindsLook.Sort
		for hour: String in HOURS:
			for where: String in WHERE:
				var view: Array = WHERE[where][0]
				for big: bool in [false, true]:
					var counts: Array[int] = []
					for metres: float in FROM:
						_pose(view[0], view[1], HOURS[hour])
						night.lamp = deg_to_rad(-15.0)
						night.point_the_lamp()
						var way := Vector2.from_angle(deg_to_rad(view[1] + 15.0 - 90.0))
						var at: Vector2 = view[0] + way * metres
						for old: Dictionary in night.spots:
							night._clear(old)
						night.spots.clear()
						_put(at, big, rng)
						night._show_signs()
						await get_tree().process_frame
						await get_tree().process_frame
						var x: float = night.rig.camera.unproject_position(Vector3(at.x, 0, at.y)).x
						var with_it := _drawn(x)
						if sort == "0":
							for find: Dictionary in night.spots:
								_hide(find, false)
						else:
							look.signs.clear()
						look._apply()
						var without := _drawn(x)
						counts.append(_changed(with_it, without, SHOWS))
						for find: Dictionary in night.spots:
							_hide(find, true)
					print("reach,%s,%s,%s,%s,%s" % [sort, hour, where, "big" if big else "small", ",".join(counts.map(str))])
	get_tree().quit()

func _hide(find: Dictionary, shown: bool) -> void:
	(find.thing_node as Node3D).visible = shown
	(find.room_node as Node3D).visible = shown

func _drawn(x: float) -> PackedByteArray:
	RenderingServer.force_draw(false)
	var image := night.get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_L8)
	return image.get_region(Rect2i(clampi(int(x) - 220, 0, 840), 340, 440, 330)).get_data()

func _changed(a: PackedByteArray, b: PackedByteArray, by: float) -> int:
	var count := 0
	for i in a.size():
		count += int(absi(a[i] - b[i]) > by * 255.0)
	return count

# The three ideas for home, as they look after a few nights
func _home() -> void:
	await _size_window()
	night.book.found = ["mugs", "lease", "heights"] as Array[String]
	night.book.night = 1
	night.book.aboard = [{"id": "key", "home_id": "ropewalk", "kind": "possession", "name": ""}] as Array[Dictionary]
	night.doing = 3
	night.hud.visible = false
	night.table.open(night.book)
	for way in 3:
		night.table.way = way
		night.table._write()
		await _frames_go(6)
		night.table._said = ""
		night.table._put = false
		if way != 1:
			await _snap("%s/home-%d-before.png" % [asked.home, way])
			await _frames_go(1)
			await _tap("act")
		await _snap("%s/home-%d.png" % [asked.home, way])
	get_tree().quit()

# Presses anything at all for a few minutes of game time, jumping about, and checks nothing comes loose
func _mash() -> void:
	const BUTTONS := ["move_left", "move_right", "move_up", "move_down", "throttle", "astern", "act", "back", "look_left", "look_right", "look_up", "look_down",
		"fish_log", "next_target", "rest"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(asked.mash)
	var seen := {}
	var landed := 0
	for turn in 700:
		var button: String = BUTTONS[rng.randi_range(0, BUTTONS.size() - (1 if rng.randf() < 0.03 else 2))]
		if rng.randf() < 0.5:
			button = ["act", "throttle", "astern", "move_left"][rng.randi_range(0, 3)]
		Input.action_press(button)
		await _frames_go(rng.randi_range(1, 25))
		if rng.randf() < 0.8:
			Input.action_release(button)
		if turn % 40 == 0 and not night.spots.is_empty() and night.doing == 0:
			night.barge.position = Vector3(night.spots[0].at.x + 3.0, 0, night.spots[0].at.y)
			night.barge.velocity = Vector3.ZERO
		seen[night.doing] = seen.get(night.doing, 0) + 1
		landed = maxi(landed, night.book.aboard.size())
		var at: Vector3 = night.barge.position
		if not at.is_finite() or not night.rig.camera.global_transform.is_finite():
			print("BROKEN: lost at turn ", turn)
			break
		if night.map.clearance(Vector2(at.x, at.z)) < 0.5:
			print("BROKEN: inside a wall at ", at, " while doing ", night.doing)
			break
		if night.book.used() > FindsBook.HOLD:
			print("BROKEN: hold overfull")
			break
		if night.doing == 1 and night.haul == null:
			print("BROKEN: hauling nothing")
			break
		if night.doing == 0 and not night.hud.visible:
			print("BROKEN: prompts gone")
			break
		if night.doing != 3 and night.stowed.size() != night.book.aboard.size():
			print("BROKEN: deck and hold disagree")
			break
		if turn == 350:  # Carry in halfway, then carry on mashing
			night.barge.position = Vector3(-10, 0, 10)
			night.barge.velocity = Vector3.ZERO
	print("Mashed: turns in each state ", seen, ", most aboard ", landed, ", nights ", night.book.night)
	get_tree().quit()

# Sails up to a big thing and a small one from 80 m off, sweeping the lamp if that's the sign, for a film
func _approach() -> void:
	var hour: String = asked.get("hour", "night")
	var view: Array = WHERE[asked.get("where", "far")][0]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for find: Dictionary in night.spots:
		night._clear(find)
	night.spots.clear()
	_pose(view[0], view[1], HOURS[hour])
	night.hour = HOURS[hour]
	night.has_turned = hour == "dawn"
	for it: Array in [[true, 9.0, 72.0], [false, -13.0, 50.0]]:
		_put(view[0] + Vector2.from_angle(deg_to_rad(view[1] + it[1] - 90.0)) * it[2], it[0], rng)
	night._show_signs()
	night.lamp = 0.5
	await _frames_go(4)
	Input.action_press("throttle")
	for turn in 2:
		_hold("look_left", 0.0)
		_hold("look_right", 0.8)
		await _frames_go(16)
		_hold("look_right", 0.0)
		_hold("look_left", 0.8)
		await _frames_go(16)
	_hold("look_left", 0.0)
	await _frames_go(60)
	get_tree().quit()

# Starts beside the nearest big thing, for filming one haul
func _close_up() -> void:
	var find: Dictionary = night.spots.filter(func(it: Dictionary) -> bool: return it.big)[0]
	_pose(find.at + Vector2(2.5, 6.5), float(asked.get("bearing", "300")), HOURS[asked.get("hour", "night")])
	night.hour = HOURS[asked.get("hour", "night")]
	night.has_turned = asked.get("hour", "night") == "dawn"
	await _frames_go(20)
	await _bring_up()
	await _frames_go(30)
	get_tree().quit()

func _bring_up() -> void:
	await _tap("act")
	var clock := 0.0
	var aim := INF
	while night.haul != null and not night.haul.landed and clock < 60.0:
		clock += get_process_delta_time()
		var haul: FindsHaul = night.haul
		if haul is BalanceHaul:
			var balance := haul as BalanceHaul
			if aim == INF:  # First try from the middle, as a newcomer would
				aim = 0.0 if asked.has("newcomer") else balance.thing.weight_at * 0.9
			var side: float = night._side
			var off: float = (aim - balance.hook) * side
			if balance.hooked and balance.strain > 0.04:
				aim = balance.thing.weight_at * 0.95
				_hold("act", 0.0)
			elif balance.hooked:
				if Input.is_action_pressed("act") or absf(aim - balance.hook) < 0.08:
					_hold("act", 1.0)
			elif absf(off) > 0.06:
				_hold("act", 0.0)
				_hold("move_right", 1.0 if off > 0.0 else 0.0)
				_hold("move_left", 1.0 if off < 0.0 else 0.0)
			else:
				_hold("move_right", 0.0)
				_hold("move_left", 0.0)
				_hold("act", 1.0)
		elif haul is TowHaul:
			var tow := haul as TowHaul
			_steer_for(Vector2.ZERO if tow.is_out else Vector2.from_angle(tow.gap))
		else:
			_hold("act", 0.0 if (haul as TodayHaul).sim.telling() or haul.strain > 0.8 else 1.0)
		await get_tree().process_frame
	_hold("act", 0.0)
	_steer_for(Vector2.ZERO)
	print("%-28s %4.1f s, sank %d, choices %d" % [night.spot.name, clock, night.haul.sinkings if night.haul != null else -1, night.haul.decisions if night.haul != null else -1])
	await _frames_go(75)
	await _tap("act")
