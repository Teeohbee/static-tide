extends SceneTree
# Prints how often simulated players snap the line, land a haul clean, and land it inside par, for every dial
# profile at every difficulty. Balance against the simulated humans, not the perfect bot: the bot never misses.
#   godot --headless --path . -s res://tools/haul_balance.gd
# Ported from Deadcast's planning/deadcast/tools/haul-human-sim.js. Seeded, so two runs print the same report;
# the JS used Math.random, so its numbers wobble by a few points from run to run.

const STEP_SECONDS := 1.0 / 60.0
const STEP_LIMIT := 3600
const HAULS_PER_CELL := 200
const SEED := 58

var human_random := RandomNumberGenerator.new()


func _init() -> void:
	human_random.seed = SEED
	seed(SEED)  # HaulSim's erratic gaps use the engine's randf() when no ParkMiller is given
	var players := {
		"hold only": func(_haul: HaulSim, _memory: Dictionary) -> bool: return true,
		"perfect bot": HaulSim.expert_play,
		"attentive (0.35s, 5% miss)": human_play.bind(0.35, 0.05, 0.6),
		"average (0.45s, 10% miss)": human_play.bind(0.45, 0.10, 1.0),
		"first-timer (0.55s, 20% miss)": human_play.bind(0.55, 0.20, 1.5),
	}
	for difficulty_name: String in HaulSim.difficulty_names():
		print("== %s" % difficulty_name)
		for player_name: String in players:
			var cells: Array[String] = []
			for profile_name: String in HaulSim.profile_names():
				cells.append(measure_cell(profile_name, difficulty_name, players[player_name]))
			print("  %-30s %s" % [player_name, " | ".join(cells)])
	quit()


func measure_cell(profile_name: String, difficulty_name: String, player: Callable) -> String:
	var dials := HaulSim.profile(profile_name)
	var par_seconds := HaulSim.par(dials, difficulty_name)
	var snapped := 0
	var clean := 0
	var perfect := 0
	for haul_number in HAULS_PER_CELL:
		var haul := HaulSim.new(dials, difficulty_name)
		var memory := {}
		var steps := 0
		while haul.phase != HaulSim.DONE and steps < STEP_LIMIT:
			var holding: bool = player.call(haul, memory)
			haul.step(STEP_SECONDS, holding)
			steps += 1
		if haul.outcome == HaulSim.SNAP:
			snapped += 1
		if haul.outcome == HaulSim.CLEAN:
			clean += 1
			if haul.elapsed <= par_seconds:
				perfect += 1
	return "%s snap %3d%% clean %3d%% perf %3d%%" % [
		profile_name, percent(snapped), percent(clean), percent(perfect)]


func percent(count: int) -> int:
	return roundi(100.0 * count / HAULS_PER_CELL)


# A human-ish player. Each warning gets its own reaction time, about reaction_mean give or take 0.12s, and
# sometimes goes unnoticed. They only glance at the load bar every glance_seconds, so they let go late, and when
# the line strains in the red they take a moment to notice that too.
func human_play(haul: HaulSim, memory: Dictionary, reaction_mean: float, miss_chance: float,
		glance_seconds: float) -> bool:
	# A new warning: roll how fast this one is noticed, and whether it is noticed at all
	if haul.warned and memory.get("warning_for", -1.0) != haul.next_hit:
		memory.warning_for = haul.next_hit
		memory.reaction = maxf(0.15, reaction_mean + 0.12 * human_random.randfn())
		memory.missed = human_random.randf() < miss_chance
	if haul.telling() and not memory.missed and (haul.tell - (haul.next_hit - haul.elapsed)) >= memory.reaction:
		return false

	memory.until_glance = memory.get("until_glance", 0.0) - STEP_SECONDS
	if memory.until_glance <= 0.0:
		memory.until_glance = glance_seconds
		memory.seen_load = haul.line_load
	if memory.seen_load > 80.0:
		memory.cool = true
	if memory.get("cool", false) and haul.line_load < 45.0:
		memory.cool = false
		memory.seen_load = haul.line_load

	if haul.strain > 0.0:
		memory.time_in_red = memory.get("time_in_red", 0.0) + STEP_SECONDS
		if not memory.has("red_reaction"):
			memory.red_reaction = maxf(0.2, reaction_mean + 0.1 + 0.12 * human_random.randfn())
		if memory.time_in_red >= memory.red_reaction:
			memory.cool = true
			memory.time_in_red = 0.0
			memory.erase("red_reaction")
	else:
		memory.time_in_red = 0.0
	return not memory.get("cool", false)
