extends SceneTree
# How each haul goes for simulated players. They can't say what's fun.
#   godot --headless --path . -s res://lookdev/finds/haul_trial.gd

const STEP := 1.0 / 30.0
const GIVES_UP := 60.0
const TRIES := 200
const PLAYERS := ["careful", "average", "first-timer", "only holds", "does nothing"]
const EYE := {"careful": 0.15, "average": 0.3, "first-timer": 0.45}  # Metres out when judging where the weight is
const REACTS := {"careful": 0.35, "average": 0.45, "first-timer": 0.7}
const MISSES := {"careful": 0.05, "average": 0.1, "first-timer": 0.2}

var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.seed = 58
	seed(58)
	for kind: GDScript in [TodayHaul, BalanceHaul, TowHaul, RockHaul]:
		for big: bool in [false, true]:
			print("== %s, %s" % [kind.title(), "big" if big else "small"])
			for player: String in PLAYERS:
				_report(kind, player, big)
	quit()

func _report(kind: GDScript, player: String, big: bool) -> void:
	var lands := 0
	var clean := 0
	var choices := 0
	var times: Array[float] = []
	for i in TRIES:
		var haul: FindsHaul = kind.new(FindsHaul.made_up(rng, big))
		_play(haul, player)
		choices += haul.decisions
		if haul.landed:
			lands += 1
			times.append(haul.elapsed)
			if haul.sinkings == 0 and not (haul is TodayHaul and haul.sim.hits > 0):
				clean += 1
	times.sort()
	var middle := times[times.size() >> 1] if not times.is_empty() else 0.0
	var slow := times[int(times.size() * 0.9)] if not times.is_empty() else 0.0
	print("  %-13s lands %3d%%  first try %3d%%  median %4.1f s  slowest tenth %4.1f s  choices %.1f" % [player,
		100 * lands / float(TRIES), 100 * clean / float(TRIES), middle, slow, choices / float(TRIES)])

func _play(haul: FindsHaul, player: String) -> void:
	var memory := {"swing_off": 0.0}
	if haul is TowHaul:
		_put_boat(haul)
	while not haul.landed and haul.elapsed < GIVES_UP:
		var act := player == "only holds"
		var stick := Vector2.ZERO
		if haul is TowHaul:
			_drive(haul, player, memory)
		elif player in EYE:
			if haul is TodayHaul:
				act = _as_today(haul, player, memory)
			elif haul is BalanceHaul:
				var plan := _balance(haul, player, memory)
				act = plan.z > 0.0
				stick = Vector2(plan.x, 0)
			elif haul is RockHaul:
				act = _rock(haul, player, memory)
		haul.step(STEP, act, stick)

func _as_today(haul: TodayHaul, player: String, memory: Dictionary) -> bool:
	var sim := haul.sim
	if sim.warned and memory.get("for", -1.0) != sim.next_hit:
		memory["for"] = sim.next_hit
		memory.reaction = maxf(0.15, rng.randfn(REACTS[player], 0.12))
		memory.missed = rng.randf() < MISSES[player]
	if sim.telling() and not memory.missed and sim.tell - (sim.next_hit - sim.elapsed) >= memory.reaction:
		return false
	if sim.line_load > 80.0:
		memory.cool = true
	elif sim.line_load < 45.0:
		memory.cool = false
	return not memory.get("cool", false)

# Judges the balance by eye, lifts, and if it tips sets it down and moves the hook the way it tipped. A first-timer starts in the middle.
func _balance(haul: BalanceHaul, player: String, memory: Dictionary) -> Vector3:
	if not memory.has("aim"):
		memory.aim = 0.0 if player == "first-timer" else clampf(haul.thing.weight_at + rng.randfn(0.0, EYE[player]), -haul.thing.half, haul.thing.half)
		memory.sinkings = 0
		memory.think = REACTS[player] * 2.0
	if haul.hooked:
		if haul.strain > 0.02:
			memory.saw = memory.get("saw", 0.0) + STEP
		if memory.get("saw", 0.0) > REACTS[player] and rng.randf() > MISSES[player] * 0.5:
			memory.setting_down = true
		if memory.get("setting_down", false):
			memory.read = haul.tilt if absf(haul.tilt) > absf(memory.get("read", 0.0)) else memory.get("read", 0.0)
			return Vector3.ZERO
		memory.hook_was = haul.hook
		memory.tilt_was = haul.tilt
		return Vector3(0, 0, 1)
	if memory.get("setting_down", false) or haul.sinkings > memory.sinkings:
		var read: float = memory.get("read", memory.get("tilt_was", 0.0))
		memory.aim = clampf(haul.hook + tan(read) * BalanceHaul.HANG + rng.randfn(0.0, EYE[player] * 0.7), -haul.thing.half, haul.thing.half)
		memory.setting_down = false
		memory.sinkings = haul.sinkings
		memory.erase("read")
		memory.saw = 0.0
		memory.think = REACTS[player]
	memory.think -= STEP
	var to_go: float = memory.aim - haul.hook
	if absf(to_go) > 0.06:
		return Vector3(signf(to_go), 0, 0)
	return Vector3(0, 0, 1.0 if memory.think <= 0.0 else 0.0)

func _rock(haul: RockHaul, player: String, memory: Dictionary) -> bool:
	var towards := haul.phase < PI
	if towards != memory.get("was", false):
		memory.was = towards
		memory.wait = maxf(0.05, rng.randfn(REACTS[player] * 0.7, 0.1))
		memory.next = towards if rng.randf() > MISSES[player] else not towards
	memory.wait -= STEP
	if memory.wait <= 0.0:
		memory.holds = memory.next
	return memory.get("holds", false)

# --- Towing: the tug's own steering, starting anywhere round the room ---

func _put_boat(haul: TowHaul) -> void:
	haul.gap = rng.randf_range(-PI, PI)
	haul.boat = Vector2.from_angle(rng.randf_range(-PI, PI)) * rng.randf_range(2.0, 5.0)
	haul.set_meta("heading", rng.randf_range(-PI, PI))

func _drive(haul: TowHaul, player: String, memory: Dictionary) -> void:
	var rudder := 0.0
	var throttle := 1.0 if player == "only holds" and not haul.is_out else 0.0  # Straight ahead, however it points
	var heading: float = haul.get_meta("heading")
	if player in EYE:
		if not memory.has("way"):  # Reads the gap off the walls; a first-timer only goes ahead until it catches
			memory.way = haul.gap + rng.randfn(0.0, EYE[player]) if player != "first-timer" else Vector2(-sin(heading), -cos(heading)).angle()
			memory.think = REACTS[player] * 2.0
		if haul.is_caught:
			memory.caught = memory.get("caught", 0.0) + STEP
			if memory.caught > REACTS[player] * 2.0:
				memory.caught = 0.0
				memory.way = haul.gap + rng.randfn(0.0, EYE[player])
		memory.think -= STEP
		if memory.think <= 0.0 and not haul.is_out:
			var way := Vector2.from_angle(memory.way)
			var off := angle_difference(heading, atan2(-way.x, -way.y))
			rudder = clampf(-off / 0.2, -1.0, 1.0)
			throttle = 1.0 if absf(off) < 0.5 else 0.35
	var velocity := Vector3(haul.boat_velocity.x, 0, haul.boat_velocity.y)
	var motion := BargeMotion.boat(velocity, heading, rudder, throttle, Barge.MAX_SPEED, Barge.ACCEL, STEP)
	haul.set_meta("heading", motion.heading)
	haul.boat_velocity = Vector2(motion.velocity.x, motion.velocity.z)
	haul.boat += haul.boat_velocity * STEP
