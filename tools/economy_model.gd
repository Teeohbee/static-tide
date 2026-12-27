class_name EconomyModel
extends RefCounted
# A light player's run through the story, worked out from the game's data (plan K4): jobs in order, a few nights
# each, a few fish a day and one salvage a night, buying only the access upgrades the jobs need. Tests check the
# economy's shape on it, and tools/economy_balance.gd prints it. Nodeless and read-only.

const LIGHT_DAY_CATCH := 5  # Fish sold a day by someone who fishes between the story's errands
const SALVAGE_A_NIGHT := 1  # Of the three hauls, one is salvage
const TYPICAL_CONDITION := 0.93  # How whole an average player lands salvage (test_steer_players)
const IMPOSSIBLE := 1 << 30  # The cost of a gate no tier meets

# The sites a job's records lie at
static func job_sites(job_id: String) -> Array[String]:
	var sites: Array[String] = []
	var records: Array = JobBook.load_job(job_id).get("records", [])
	for site: String in FishDb.SPOTS:
		for record: Dictionary in DiveSession.site_pool(site):
			if record.id in records and not site in sites:
				sites.append(site)
	return sites

# What a day's catch sells for on average at these sites, for a light player: starter reel, so no heavy fish; ordinary
# weather and seasons, so none of the fish that only bite in a season, a weather or after a story flag; no night fish.
# Each fish weighted by how often it bites, its price averaged across its size range.
static func day_catch_price(sites: Array) -> float:
	var total := 0.0
	var weights := 0.0
	for fish: Dictionary in FishDb.all():
		if not _an_ordinary_day_catch(fish):
			continue
		if not sites.any(func(site: String) -> bool: return site in fish.spots):
			continue
		total += _price_across_sizes(fish) * float(fish.rarity)
		weights += float(fish.rarity)
	return total / weights if weights > 0.0 else 0.0

static func _an_ordinary_day_catch(fish: Dictionary) -> bool:
	if fish.time == "night" or int(fish.value) <= 0 or fish.get("heavy", false):
		return false
	return not (fish.has("seasons") or fish.has("weather") or fish.has("requires_flag"))

static func _price_across_sizes(fish: Dictionary) -> float:
	const SAMPLES := 10
	var total := 0.0
	for sample in SAMPLES:
		var weight := lerpf(float(fish.weight[0]), float(fish.weight[1]), (sample + 0.5) / SAMPLES)
		total += FishDb.price(fish, weight)
	return total / SAMPLES

# What one salvage haul at a site pays: the cheapest record in the winch's reach that isn't in landed, which it then
# joins, or nothing once they're all up
static func land_salvage(site: String, levels: Dictionary, landed: Dictionary) -> int:
	var waiting := Upgrades.records_in_reach(DiveSession.site_pool(site), levels).filter(
		func(record: Dictionary) -> bool: return record.kind == "salvage" and not landed.has(record.id))
	if waiting.is_empty():
		return 0
	waiting.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.credits) < int(b.credits))
	landed[waiting[0].id] = true
	return int(waiting[0].credits)

# What an average player is paid for a full hold on a night out hauling. story_run never goes, so no job relies on it.
static func full_hold_pay() -> float:
	var worth: int = SalvageThing.records().reduce(func(sum: int, record: Dictionary) -> int: return sum + int(record.worth), 0)
	return float(worth) / SalvageThing.records().size() * HaulNight.HOLD * TYPICAL_CONDITION

# The access upgrades (entry id, tier) a job needs: the engine for its sites, the winch for its deepest record, the
# antenna for the relay call that offers it
static func access_needed(job_id: String) -> Array[Dictionary]:
	var needed: Array[Dictionary] = []
	var engine_tier := 0
	for site in job_sites(job_id):
		var engine_name := Upgrades.engine_needed_for(site)
		for tier in Upgrades.max_level("engine"):
			if Upgrades.get_entry("engine").tiers[tier].name == engine_name:
				engine_tier = maxi(engine_tier, tier + 1)
	var deepest := 1
	var records: Array = JobBook.load_job(job_id).get("records", [])
	for site: String in FishDb.SPOTS:
		for record: Dictionary in DiveSession.site_pool(site):
			if record.id in records:
				deepest = maxi(deepest, int(record.get("depth", 1)))
	var antenna_range := 0
	for relay_script in RelayScripts.all_scripts():
		for step: Dictionary in relay_script.steps:
			if step.get("do", "") == RelayScripts.ACTION_OPEN_JOB and step.get("job", "") == job_id:
				antenna_range = maxi(antenna_range, int(relay_script.trigger.get("min_antenna", 0)))
	for upgrade: Array in [["engine", engine_tier], ["winch", deepest - 1], ["antenna", antenna_range]]:
		if upgrade[1] > 0:
			needed.append({"id": upgrade[0], "tier": upgrade[1]})
	return needed

# The run: {job_pay, fish, salvage, earned, gates: [{job, upgrade, cost, cash_before}]}. Gates are bought as their
# job comes up, every tier on the way.
static func story_run() -> Dictionary:
	var run := {"job_pay": 0, "fish": 0, "salvage": 0, "earned": 0, "gates": []}
	var levels := {}
	var landed := {}
	var cash := 0.0
	for job_id in JobBook.job_ids():
		for need in access_needed(job_id):
			while Upgrades.level(levels, need.id) < need.tier:
				if Upgrades.is_maxed(levels, need.id):
					# A job asks for more than the best tier: report a gate nobody can afford rather than crash
					run.gates.append({"job": job_id, "upgrade": "%s tier %d (there's no such tier)" % [need.id, need.tier],
						"cost": IMPOSSIBLE, "cash_before": int(cash)})
					break
				var cost := Upgrades.cost(levels, need.id)
				run.gates.append({"job": job_id, "upgrade": Upgrades.next_tier(levels, need.id).name, "cost": cost,
					"cash_before": int(cash)})
				cash -= cost
				levels[need.id] = Upgrades.level(levels, need.id) + 1
		var sites := job_sites(job_id)
		var nights := sites.size() + 1  # One night a site, and one more for a messy haul or a wrong guess
		var fish := int(nights * LIGHT_DAY_CATCH * day_catch_price(sites))
		var salvage := 0
		for haul in nights * SALVAGE_A_NIGHT:
			salvage += land_salvage(sites[haul % sites.size()], levels, landed)
		var pay := int(JobBook.load_job(job_id).get("pay", 0))
		run.fish += fish
		run.salvage += salvage
		run.job_pay += pay
		cash += fish + salvage + pay
	run.earned = run.job_pay + run.fish + run.salvage
	return run

# Every tier of every upgrade and every piece of decor
static func everything_costs() -> int:
	var total := 0
	for entry: Dictionary in Upgrades.all():
		if entry.id in Parked.ONLY_HERE:
			continue
		for tier: Dictionary in entry.tiers:
			total += int(tier.cost)
	return total
