class_name WardAudit
extends RefCounted
# Every check on how the ward is built and got about in, each giving back lines saying what's wrong and where.
# Nothing wrong is an empty list. tools/ward_audit.tscn prints them all; test_ward_audit.gd holds them to nothing.

const STEP := 1.0 / 60.0
const HULL_LENGTH := 8.8
const SMALLEST_LOOKS_OPEN := 2.2  # Narrower than this no one would try it...
const LOOK_AHEAD := 3.5

var solids := WardSolids.of_the_ward()
var water := WardWater.new(solids)
var decks := WardDecks.of_the_ward()
var ward: Ward
var _said: Array[String] = []

func _init(in_ward: Ward) -> void:
	ward = in_ward

static func names() -> Array[String]:
	return ["support", "doubled_faces", "footing", "people", "routes", "gaps", "banks", "drive", "camera", "walk", "camera_on_foot", "zones", "approach_afloat", "approach_on_foot"]

func run(check: String) -> Array[String]:
	_said = []
	call("_check_" + check)
	return _said

func _say(what: String, at: Vector3) -> void:
	_said.append("%s at (%.1f, %.1f, %.1f)" % [what, at.x, at.y, at.z])

static func _flat(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)

# --- What's built ---

func _check_support() -> void:
	for shape in solids.unsupported():
		_say("nothing holds up %s %s" % [shape.part, WardPalette.Role.find_key(shape.role)], shape.middle())
	for end in solids.loose_ends():
		_say("a cable of %s ends in the air" % end.shape.part, end.at)

func _check_doubled_faces() -> void:
	for pair in WardFaces.doubled(solids):
		_say("%s and %s share a face, %.2f m2" % [pair.a, pair.b, pair.area], pair.at)

func _check_footing() -> void:
	for spot in WardFooting.gather(WardFooting.new(solids, decks).problems()):
		_say("%s: %s" % [spot.kind, spot.what], spot.at)

func _check_people() -> void:
	const ROOM := 0.08
	var stood := {}
	for id: String in WardPlaces.passersby():
		stood[id] = WardPlaces.passersby()[id][0]
	stood["hex"] = WardPlaces.local("hex")
	stood["rui"] = WardPlaces.local("rui")
	for id: String in stood:
		var at: Vector3 = stood[id]
		if is_nan(solids.floor_under(Vector2(at.x, at.z), at.y - (0.35 if id == "rui" else 0.2), at.y + 0.2)):  # Rui is on a box behind her counter
			_say(id + " stands on nothing", at)
		for shape in WardFootprints.in_the_way(solids, at, ROOM + WardFootprints.DEEP):
			_say("%s stands in %s" % [id, shape.part], at)

# --- The water ---

func _check_routes() -> void:
	for route: String in WardPlaces.ROUTES:
		var by: Array = WardPlaces.ROUTES[route].by
		var needed: float = WardPlaces.HULL_WIDTH * (WardPlaces.MAIN_WIDTHS if WardPlaces.ROUTES[route].main else WardPlaces.SIDE_WIDTHS)
		var tight: Dictionary = water.narrowest(by)
		if tight.width < needed:
			_say("%s is %.1f m wide, not %.1f" % [route, tight.width, needed], _flat(tight.at))
		for n in by.size() - 1:
			var way := atan2(by[n].x - by[n + 1].x, by[n].y - by[n + 1].y)
			for share: float in [0.25, 0.5, 0.75]:
				var at := _flat(by[n].lerp(by[n + 1], share))
				if WardPlaces.hull_clearance(at, way) < 0.0:
					_say("the hull doesn't fit down the middle of " + route, at)
	for junction in _junctions():
		var room := water.turning_room(junction, 5.0) * 2.0
		if room < HULL_LENGTH:
			_say("only %.1f m to turn in" % room, _flat(junction))

# Where a route starts, stops or meets another
func _junctions() -> Array[Vector2]:
	var found: Array[Vector2] = []
	for route: String in WardPlaces.ROUTES:
		var by: Array = WardPlaces.ROUTES[route].by
		for end: Vector2 in [by[0], by[-1]]:
			if end not in found:
				found.append(end)
	return found

func _check_gaps() -> void:
	var told: Array[Vector2] = []
	for gap in water.tempting_gaps(WardPlaces.HULL_WIDTH * WardPlaces.SIDE_WIDTHS - 0.6, SMALLEST_LOOKS_OPEN):
		if told.any(func(p: Vector2) -> bool: return p.distance_to(gap.at) < 4.0):
			continue
		told.append(gap.at)
		_say("a gap of %.1f m that looks open, between %s" % [gap.width, gap.between], _flat(gap.at))

func _check_banks() -> void:
	var told: Array[Vector2] = []
	for spot in water.disagreements():
		if told.any(func(p: Vector2) -> bool: return p.distance_to(spot.at) < 3.0):
			continue
		told.append(spot.at)
		_say("%s by %.1f m, %s" % [spot.kind, spot.by, spot.what], _flat(spot.at))

func _check_drive() -> void:
	for simple: bool in [false, true]:
		for route: String in WardPlaces.ROUTES:
			for back: bool in [false, true]:
				var by: Array = WardPlaces.ROUTES[route].by.duplicate()
				if back:
					by.reverse()
				_sail(route + (" back" if back else "") + (", simple steering" if simple else ""), by, simple)

# A steady hand at the stick: always for the point a little further along the way
func _sail(route: String, by: Array, simple: bool) -> void:
	const FRAMES := 60 * 90
	const MOST_TOUCHING := 0.1  # Brushing a corner flat out is fine
	var barge := Barge.new()
	ward.add_child(barge)
	barge.bob_scale = 0.0
	barge.simple_steering = simple
	barge.position = _flat(by[0])
	barge.heading = atan2(-(by[1].x - by[0].x), -(by[1].y - by[0].y))
	var leg := 1
	var touching := 0
	var frames := 0
	while leg < by.size() and frames < FRAMES:
		var here := Vector2(barge.position.x, barge.position.z)
		if here.distance_to(by[leg]) < (LOOK_AHEAD if leg < by.size() - 1 else 1.5):
			leg += 1
			continue
		var along: Vector2 = (by[leg] - by[leg - 1]).normalized()
		var done := clampf((here - by[leg - 1]).dot(along) + LOOK_AHEAD, 0.0, by[leg - 1].distance_to(by[leg]))
		barge.drive((by[leg - 1] + along * done - here).normalized() * 0.9, STEP)
		frames += 1
		touching += int(barge.hull_shape.is_touching)
	if leg < by.size():
		_say("%s: the tug never got past leg %d" % [route, leg], barge.position)
	elif touching > frames * MOST_TOUCHING:
		_say("%s: scraping along for %d%% of the way" % [route, roundi(100.0 * touching / frames)], _flat(by[0]))
	barge.free()

# Behind the tug all along every route, both ways: nothing right in front of the lens, and the tug in plain sight
func _check_camera() -> void:
	const EVERY := 1.0
	const LENS := Vector3(0.45, 0.35, 0.45)
	const HIDDEN_BY := 0.12
	var rig := ward.camera_rig
	var told: Array[Vector3] = []
	for route: String in WardPlaces.ROUTES:
		for back: bool in [false, true]:
			var by: Array = WardPlaces.ROUTES[route].by.duplicate()
			if back:
				by.reverse()
			for leg in by.size() - 1:
				var way: Vector2 = by[leg + 1] - by[leg]
				for step in ceili(way.length() / EVERY):
					ward.barge.position = _flat(by[leg] + way.normalized() * step * EVERY)
					ward.barge.heading = atan2(-way.x, -way.y)
					ward.barge.velocity = Vector3.ZERO
					rig.yaw = ward.barge.heading
					var eye := rig.target(CameraRig.Shot.SAIL).origin
					var near := solids.inside(PackedVector3Array([eye - LENS, eye + LENS]), PackedVector3Array(), 0.0, true)
					var cabin := ward.barge.position + Vector3(0, 3.2, 0)
					var between := PackedVector3Array()
					for corner: Vector3 in [Vector3.ZERO, Vector3(HIDDEN_BY, HIDDEN_BY, HIDDEN_BY)]:
						between.append_array([eye.lerp(cabin, 0.05) + corner, eye.lerp(cabin, 0.8) + corner])
					var hiding := solids.inside(between, _axes_of(cabin - eye), 0.0).filter(func(shape: WardSolids.Shape) -> bool:
						return shape.role != WardPalette.Role.CABLE)
					if (near.is_empty() and hiding.is_empty()) or told.any(func(p: Vector3) -> bool: return p.distance_to(eye) < 3.0):
						continue
					told.append(eye)
					_say("%s%s: %s %s" % [route, " back" if back else "", (hiding if near.is_empty() else near)[0].part,
						"hides the tug" if near.is_empty() else "fills the view"], eye)

# All over the decks, looking every way round: the lens is hardly ever inside something
func _check_camera_on_foot() -> void:
	const WAYS := 8
	const MOST_INSIDE := 0.02
	const LENS := Vector3.ONE * 0.2
	var rig := ward.camera_rig
	var trodden := WardFooting.new(solids, decks).trodden
	var looked := 0
	var inside: Array[String] = []
	for i in range(0, trodden.size(), 2):
		ward.walker.position = trodden[i]
		for way in WAYS:
			rig.yaw = way * TAU / WAYS
			var eye := rig.target(CameraRig.Shot.WALK).origin
			var near := solids.inside(PackedVector3Array([eye - LENS, eye + LENS]), PackedVector3Array(), 0.0, true)
			looked += 1
			if not near.is_empty():
				inside.append("%s fills the view from %s" % [near[0].part, trodden[i].snappedf(0.1)])
	if inside.size() > looked * MOST_INSIDE:
		_said.append("%d of %d views on foot are from inside something" % [inside.size(), looked])
		_said.append_array(inside)

static func _axes_of(along: Vector3) -> PackedVector3Array:
	var side := along.cross(Vector3.UP).normalized()
	return PackedVector3Array([along.normalized(), side, along.cross(side).normalized()])

# --- The decks ---

# From each mooring to the middle and both ends of every deck, every door, ladder and person, and back again
func _check_walk() -> void:
	const ENDS := 0.6
	var walker := Walker.new()
	ward.add_child(walker)
	for person: Array in WardPlaces.passersby().values():
		decks.add_person(person[0])
	var reached := {}
	var to_reach := {}
	for i in decks.strips.size():
		var strip := decks.strips[i]
		var inset := minf(ENDS / strip.run().length(), 0.5)
		for t: float in [inset, 0.5, 1.0 - inset]:
			if strip.is_taken(Vector2(lerpf(strip.a.x, strip.b.x, t), lerpf(strip.a.z, strip.b.z, t))):
				continue
			to_reach["deck %d, %d%% along" % [i, roundi(t * 100)]] = Vector3(lerpf(strip.a.x, strip.b.x, t), strip.height(t), lerpf(strip.a.z, strip.b.z, t))
	for link in decks.links:
		to_reach[link.text + str(link.at)] = link.at
	for id: String in WardPlaces.passersby():
		to_reach[id] = WardPlaces.passersby()[id][0]
	for dock: String in WardPlaces.DOCKS:
		var step: Vector3 = WardPlaces.DOCKS[dock].step
		var seen := WardRoute.reachable(decks, step)
		for place: String in to_reach:
			var there := WardRoute.way_through(seen, to_reach[place], 1.3)
			if there.is_empty():
				reached[place] = reached.get(place, false) or step.distance_to(to_reach[place]) <= 1.3
				continue
			reached[place] = true
			_walk(walker, "from %s to %s" % [dock, place], step, there)
			_walk(walker, "back along the way from %s to %s" % [dock, place], there[-1].at, _back(there))
		_check_the_way_home(dock, seen)
	for place: String in to_reach:
		if not reached.get(place, false):
			_say(place + " can't be walked to", to_reach[place])
	walker.free()
	decks = WardDecks.of_the_ward()

# The last stretch on one floor, the other way
static func _back(steps: Array[Dictionary]) -> Array[Dictionary]:
	var back: Array[Dictionary] = []
	for i in range(steps.size() - 1, -1, -1):
		back.append({"at": steps[i].at, "link": {}})
		if not steps[i].link.is_empty():
			break
	return back

# From the far end of each door and ladder there's a way back to the mooring
func _check_the_way_home(dock: String, seen: Dictionary) -> void:
	var step: Vector3 = WardPlaces.DOCKS[dock].step
	for cell: Dictionary in seen.values():
		if not cell.link.is_empty() and WardRoute.on_foot(decks, cell.at, step, 0.5).is_empty():
			_say("no way back to %s after '%s'" % [dock, cell.link.text], cell.at)

func _walk(walker: Walker, way: String, from: Vector3, steps: Array[Dictionary]) -> void:
	const FRAMES := 240
	if steps.is_empty():
		_say(way + ": no way", from)
		return
	walker.place(decks, from, 0.0)
	for step in steps:
		if not step.link.is_empty():
			walker.place(decks, step.link.to, 0.0)
			continue
		for frame in FRAMES:
			var off := Vector2(step.at.x - walker.position.x, step.at.z - walker.position.z)
			if off.length() < 0.15:
				break
			walker.walk(off.normalized() * clampf(off.length() * 3.0, 0.3, 1.0), STEP)
			if frame == FRAMES - 1:
				_say("%s: stuck" % way, walker.position)
				return

# --- What A does ---

# Two things in the same reach are fine when you can face one or the other: they have to lie different ways
func _check_zones() -> void:
	const APART := 1.0
	var afloat := _offers_afloat()
	for i in afloat.size():
		if not _can_be_reached(afloat[i]) and not WardPlaces.LOCALS.has(afloat[i].id):
			_say(afloat[i].text + " can't be reached by water", afloat[i].from)
		for j in range(i + 1, afloat.size()):
			if TargetPicker._away(afloat[i].from, afloat[j].from) < APART * 4.0:
				_say("%s and %s are on top of each other" % [afloat[i].text, afloat[j].text], afloat[i].from)
	var ashore := _offers_on_foot()
	for i in ashore.size():
		for j in range(i + 1, ashore.size()):
			if ashore[i].at.distance_to(ashore[j].at) < APART:
				_say("%s and %s are on top of each other" % [ashore[i].text, ashore[j].text], ashore[i].at)

func _can_be_reached(offer: Dictionary) -> bool:
	return WardPlaces.ROUTES.values().any(func(route: Dictionary) -> bool:
		return route.by.any(func(p: Vector2) -> bool:
			return not WardRoute.by_water(p, Vector2(offer.from.x, offer.from.z)).is_empty() or WardRoute._is_clear_run(p, Vector2(offer.from.x, offer.from.z))))

func _offers_afloat() -> Array[Dictionary]:
	return (ward.mode_controllers[Ward.Mode.ROAM] as RoamMode)._offers(Clock.Phase.DAY)

func _offers_on_foot() -> Array[Dictionary]:
	var found := {}
	for y: float in [0.5, 2.0, 5.0, 8.0, 14.1]:
		ward.walker.position.y = y
		for offer in ward.walking._offers():
			found[offer.id] = offer
	var offers: Array[Dictionary] = []
	offers.assign(found.values())
	return offers

# From all round, bow toward it, at three distances: the prompt is for that, or the next button gets to it
func _check_approach_afloat() -> void:
	const WAYS := 16
	const NEEDED := 0.1  # Hex stands right by the mooring: the next button is how you choose
	var offers := _offers_afloat()
	for offer in offers:
		var tried := 0
		var first := 0
		for way in WAYS:
			for share: float in [0.3, 0.6, 0.9]:
				var out := Vector3(sin(way * TAU / WAYS), 0, cos(way * TAU / WAYS))
				var here: Vector3 = Vector3(offer.from.x, 0, offer.from.z) + out * offer.reach * share
				var heading := _nearest_to_facing(here, offer.at)
				if is_nan(heading):
					continue
				tried += 1
				first += int(_finds(offer, here, heading, offers))
		if tried == 0:
			_say("no water to do '%s' from" % offer.text, offer.from)
		elif first < tried * NEEDED:
			_say("'%s' comes first from only %d of %d places facing it" % [offer.text, first, tried], offer.from)

# How the tug can lie at a place with its bow nearest to something, or NAN when it can't lie there
static func _nearest_to_facing(here: Vector3, at: Vector3) -> float:
	const TURNS := [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.2, -1.2, 1.5, -1.5]
	for turn: float in TURNS:
		var heading := atan2(here.x - at.x, here.z - at.z) + turn
		if WardPlaces.hull_clearance(here, heading) >= 0.0:
			return heading
	return NAN

func _check_approach_on_foot() -> void:
	const NEEDED := 0.6
	var footing := WardFooting.new(solids, decks)
	for offer in _offers_on_foot():
		var tried := 0
		var first := 0
		for here in footing.trodden:
			if absf(here.y - offer.from.y) > WardDecks.STEP_UP + 0.1 or TargetPicker._away(here, offer.from) > offer.reach * 0.95:
				continue
			ward.walker.position = here
			var to: Vector3 = offer.at - here
			tried += 1
			first += int(_finds(offer, here, atan2(-to.x, -to.z), ward.walking._offers()))
		if tried == 0:
			_say("nowhere to stand to '%s'" % offer.text, offer.at)
		elif first < tried * NEEDED:
			_say("'%s' comes first from only %d of %d places facing it" % [offer.text, first, tried], offer.at)

# Whether it's the first thing offered. Says so if even the next button never gets to it.
func _finds(wanted: Dictionary, here: Vector3, heading: float, offers: Array[Dictionary]) -> bool:
	var picker := TargetPicker.new()
	if picker.choose(here, heading, offers).get("id", "") == wanted.id:
		return true
	for press in TargetPicker.MOST_OFFERS:
		if picker.next(here).get("id", "") == wanted.id:
			return false
	_say("'%s' can't be got to" % wanted.text, here)
	return false
