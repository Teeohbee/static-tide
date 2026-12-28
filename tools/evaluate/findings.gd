class_name Findings
extends RefCounted
# Turns played games into measures, and holds each to its limit. FIRM limits come from the spec or the project's budget; TRIAL ones are guesses for Toby to settle.

enum Limit { NONE, FIRM, TRIAL }

const PASS := "pass"
const FAIL := "FAIL"
const RECORDED := "recorded"
const NOT_MEASURED := "not measured"

var rows: Array[Dictionary] = []  # {group, measure, result, limit, firm, verdict}

func add(group: String, measure: String, result: Variant, limit := "", is_met: Variant = null, kind := Limit.NONE) -> void:
	var verdict := NOT_MEASURED if result == null else RECORDED if is_met == null else PASS if is_met else FAIL
	rows.append({"group": group, "measure": measure, "result": "-" if result == null else str(result), "limit": limit, "kind": Limit.keys()[kind].to_lower() if kind != Limit.NONE else "", "verdict": verdict})

static func mean(numbers: Array) -> float:
	return numbers.reduce(func(sum: float, n: float) -> float: return sum + n, 0.0) / maxi(numbers.size(), 1)

static func most(numbers: Array) -> float:
	return numbers.reduce(func(best: float, n: float) -> float: return maxf(best, n), 0.0)

static func _noted(game: Dictionary, what: String) -> Array:
	return game.notes.filter(func(note: Dictionary) -> bool: return note.what == what)

func judge_the_games(games: Array, script_errors: int) -> void:
	var played := games.filter(func(game: Dictionary) -> bool: return game.wandered == 0.0)
	var wandered := games.filter(func(game: Dictionary) -> bool: return game.wandered > 0.0)
	var stuck := games.filter(func(game: Dictionary) -> bool: return game.stuck != "").map(func(game: Dictionary) -> String: return "%s seed %d: %s" % [game.skill, game.seed, game.stuck])
	var lost := []
	for game: Dictionary in games:
		lost.append_array(_noted(game, "no_way") + _noted(game, "lost"))
	add("Works", "Games that got stuck, of %d played and %d wandered" % [played.size(), wandered.size()], ("%d %s" % [stuck.size(), ", ".join(stuck)]).strip_edges(), "0", stuck.is_empty(), Limit.FIRM)
	add("Works", "Walks at Home that couldn't be finished", lost.size(), "0", lost.is_empty(), Limit.FIRM)
	add("Works", "Script errors", script_errors, "0", script_errors == 0, Limit.FIRM)
	_judge_the_pace(played)
	_judge_the_finding(played)

func _judge_the_pace(played: Array) -> void:
	var average := played.filter(func(game: Dictionary) -> bool: return game.skill == "average")
	var full := average.filter(func(game: Dictionary) -> bool: return game.everything)
	if average.is_empty():
		add("Pace", "Everything about pace", null)
		return
	var nights := full.map(func(game: Dictionary) -> float: return game.nights)
	if full.size() == average.size():
		add("Pace", "Nights to find and buy everything", "%.1f" % mean(nights), "9 to 13", mean(nights) >= 9.0 and mean(nights) <= 13.0, Limit.FIRM)
		add("Pace", "Hours to find and buy everything", "%.1f" % (mean(full.map(func(game: Dictionary) -> float: return game.seconds)) / 3600.0), "about 2")
	else:
		add("Pace", "Nights to find and buy everything", null, "9 to 13")
	for skill: String in ["practised", "average", "first_timer", "holds_on"]:
		var lengths := []
		for game: Dictionary in played.filter(func(it: Dictionary) -> bool: return it.skill == skill):
			lengths.append_array(game.night_lengths.slice(0, -1))
		if lengths.is_empty():
			continue
		var minutes := mean(lengths) / 60.0
		if skill == "average":
			add("Pace", "Minutes from one casting off to the next, average player", "%.1f" % minutes, "8 to 12", minutes >= 8.0 and minutes <= 12.0, Limit.FIRM)
		else:
			add("Pace", "The same, %s" % skill.replace("_", " "), "%.1f" % minutes)
	add("Pace", "Seconds from the title to walking about", "%.0f" % mean(average.map(func(game: Dictionary) -> float: return _noted(game, "control")[0].at)))
	add("Pace", "Seconds from the title to the first thing aboard", "%.0f" % mean(average.map(func(game: Dictionary) -> float: return _noted(game, "landed")[0].at)))
	var empty := most(played.map(func(game: Dictionary) -> float: return game.longest_empty))
	add("Pace", "Longest at sea with nothing in view, seconds", "%.0f" % empty, "60", empty <= 60.0, Limit.TRIAL)
	var quiet := most(played.map(func(game: Dictionary) -> float: return game.quiet_nights))
	add("Pace", "Most nights running with nothing new", "%.0f" % quiet, "1", quiet <= 1.0, Limit.TRIAL)
	var bought := average.map(func(game: Dictionary) -> float: return share_of_nights(game, "bought"))
	add("Pace", "Nights with something bought", "%.0f%%" % (mean(bought) * 100.0), "over 75%", mean(bought) > 0.75, Limit.FIRM)
	var repeats := average.map(first_repeat).filter(func(night: float) -> bool: return night > 0.0)
	add("Pace", "First night a neighbour repeats themselves", "%.1f" % mean(repeats) if not repeats.is_empty() else "never")
	add("Pace", "Where the time goes, average player", _shares(average))

func _judge_the_finding(played: Array) -> void:
	for skill: String in ["practised", "average", "first_timer"]:
		var on_the_way := 0.0
		var landed := 0.0
		for game: Dictionary in played.filter(func(it: Dictionary) -> bool: return it.skill == skill):
			for night: Dictionary in _noted(game, "night_over").slice(1):
				on_the_way += night.on_the_way
				landed += night.landed
		if on_the_way > 0.0:
			add("Finding", "Still water sailed past after the first night, %s" % skill.replace("_", " "), "%.0f%%" % ((1.0 - landed / on_the_way) * 100.0), "the simulations assume 25%")
	add("Finding", "Places the tug got pinned", _pinned(played))
	var worst := 0.0
	for game: Dictionary in played:
		for night in range(1, int(game.nights) + 1):
			worst = maxf(worst, _noted(game, "landed").reduce(func(sum: float, it: Dictionary) -> float: return sum + (it.fetched if it.night == night and it.treasure == "" else 0.0), 0.0))
	add("Choices", "Most credits lost by giving up a night", "%.0f" % worst)

# A game stopped by its limit never got to spend its last night's money
static func share_of_nights(game: Dictionary, what: String) -> float:
	var nights := {}
	for note: Dictionary in _noted(game, what):
		if note.night > 0:
			nights[note.night] = true
	return float(nights.size()) / maxf(game.nights - float(not game.everything), 1.0)

static func first_repeat(game: Dictionary) -> float:
	for note: Dictionary in _noted(game, "line"):
		if not note.is_new:
			return note.night
	return 0.0

static func _shares(games: Array) -> String:
	var totals := {}
	var all := 0.0
	for game: Dictionary in games:
		for doing: String in game.doing:
			totals[doing] = totals.get(doing, 0.0) + game.doing[doing]
			all += game.doing[doing]
	var doings := totals.keys()
	doings.sort_custom(func(a: String, b: String) -> bool: return totals[a] > totals[b])
	return ", ".join(doings.map(func(doing: String) -> String: return "%s %.0f%%" % [doing, totals[doing] / all * 100.0]))

# Within ten metres of each other counts as one place
static func _pinned(games: Array) -> String:
	var places := {}
	for game: Dictionary in games:
		for night: Dictionary in _noted(game, "night_over"):
			for at: Array in night.backed_off:
				var here := Vector2(at[0], at[1])
				var known := places.keys().filter(func(place: Vector2) -> bool: return place.distance_to(here) < 10.0)
				var place: Vector2 = here.round() if known.is_empty() else known[0]
				places[place] = places.get(place, 0) + 1
	var worst := places.keys()
	worst.sort_custom(func(a: Vector2, b: Vector2) -> bool: return places[a] > places[b])
	return "none" if worst.is_empty() else ", ".join(worst.slice(0, 5).map(func(place: Vector2) -> String: return "(%.0f, %.0f) x%d" % [place.x, place.y, places[place]]))

# --- What choices are worth, by the rules alone ---

func judge_the_choices(lifts_each: int) -> void:
	var kept := {}
	for skill: SteerPlayer.Skill in [SteerPlayer.Skill.AVERAGE, SteerPlayer.Skill.FIRST_TIMER, SteerPlayer.Skill.HOLDS_ON]:
		kept[skill] = lift_everything(skill, lifts_each).x
	var average: float = kept[SteerPlayer.Skill.AVERAGE]
	var holding: float = kept[SteerPlayer.Skill.HOLDS_ON]
	add("Choices", "Value kept: average player", "%.0f%%" % (average * 100.0), "about 93%", absf(average - 0.93) < 0.05, Limit.FIRM)
	add("Choices", "Value kept: beginner", "%.0f%%" % (kept[SteerPlayer.Skill.FIRST_TIMER] * 100.0))
	add("Choices", "Value kept: only holding A", "%.0f%%" % (holding * 100.0), "under half", holding < 0.5, Limit.FIRM)
	var long := func(thing: SalvageThing) -> bool: return thing.right - thing.left > SteerHaul.GAPS[0] - 0.6
	var wise := lift_everything(SteerPlayer.Skill.AVERAGE, lifts_each, {}, long).x
	var level := lift_everything(SteerPlayer.Skill.ALWAYS_LEVEL, lifts_each, {}, long).x
	add("Choices", "Gained by hooking long things near one end", "%.0f points" % ((wise - level) * 100.0), "10 points", wise - level >= 0.1, Limit.TRIAL)
	for upgrade: Array in [["engine", "speed"], ["hold", "holds"], ["lamp", "reach"]]:
		var was := Upgrades.stat({}, upgrade[0], upgrade[1], Barge.MAX_SPEED if upgrade[0] == "engine" else 0.0)
		for tier in range(1, Upgrades.max_level(upgrade[0]) + 1):
			var now := Upgrades.stat({upgrade[0]: tier}, upgrade[0], upgrade[1])
			var tells: bool = upgrade[0] == "lamp" and Upgrades.stat({"lamp": tier}, "lamp", "tells") > Upgrades.stat({"lamp": tier - 1}, "lamp", "tells")
			add("Choices", "%s, tier %d" % [String(upgrade[0]).capitalize(), tier], "%s %.1f to %.1f%s" % [upgrade[1], was, now, ", and shows what's special" if tells else ""], "10% better", now >= was * 1.1 or tells, Limit.TRIAL)
			was = now
	var before := Vector3(average, 0, 0)
	before = lift_everything(SteerPlayer.Skill.AVERAGE, lifts_each)
	for tier in range(1, Upgrades.max_level("haul_winch") + 1):
		var after := lift_everything(SteerPlayer.Skill.AVERAGE, lifts_each, {"haul_winch": tier})
		add("Choices", "Winch, tier %d" % tier, "%.1f s to %.1f s a lift, %.0f%% kept to %.0f%%" % [before.y, after.y, before.x * 100.0, after.x * 100.0], "10% quicker", after.y <= before.y * 0.9, Limit.TRIAL)
		before = after
	add("Choices", "Lifts without a mark on the best winch", "%.0f%%" % (before.z * 100.0), "under 85%", before.z < 0.85, Limit.FIRM)

# Mean value kept, seconds and share unmarked
static func lift_everything(skill: SteerPlayer.Skill, each: int, levels := {}, wanted := Callable()) -> Vector3:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var total := Vector3.ZERO
	var count := 0
	for record: Dictionary in SalvageThing.records():
		for i in each:
			var thing := SalvageThing.new(record, i % 2 == 0)
			if wanted.is_valid() and not wanted.call(thing):
				continue
			var haul := SteerPlayer.play(thing, skill, rng, Upgrades.stat(levels, "haul_winch", "lifts"), Upgrades.stat(levels, "haul_winch", "knocks"))
			total += Vector3(haul.condition, haul.seconds, float(haul.condition == 1.0))
			count += 1
	return total / maxi(count, 1)

# --- The report ---

func written(about: String, last: Dictionary) -> String:
	var lines := ["# How the slice measures up", "", about, "",
		"**A pass means no known fault and paced as designed. It doesn't mean anybody enjoys it: nothing here can measure that.** The players are simulated and their habits are guesses, so trust differences between builds over the numbers themselves.", "",
		"%d failed, %d passed, %d recorded, %d not measured." % [_how_many(FAIL), _how_many(PASS), _how_many(RECORDED), _how_many(NOT_MEASURED)]]
	var group := ""
	for row in rows:
		if row.group != group:
			group = row.group
			lines.append_array(["", "## " + group, "", "| Measure | Result | Limit | Verdict | Last time |", "|---|---|---|---|---|"])
		var limit: String = row.limit + (" (trial)" if row.kind == "trial" else "")
		var before: String = last.get(row.measure, "")
		lines.append("| %s | %s | %s | %s | %s |" % [row.measure, row.result, limit, "**FAIL**" if row.verdict == FAIL else row.verdict, "same" if before == row.result else before])
	return "\n".join(lines) + "\n"

func _how_many(verdict: String) -> int:
	return rows.filter(func(row: Dictionary) -> bool: return row.verdict == verdict).size()

func results() -> Dictionary:
	var made := {}
	for row in rows:
		made[row.measure] = row.result
	return made
