extends Node
# Everything that is saved: credits, the cooler of unsold fish, the fish log, gear and barge upgrades, the tank,
# the clock and story flags.

signal changed

const DAY_START_HOUR := 18.0  # A new game opens at dusk, as the signs come on
const SAVE_VERSION := 4  # A bump adds its step to SaveMigration, or older saves start fresh
const HAS_HAULED := "has_hauled"
const HAULS_A_NIGHT := 3  # The spec says two or three
const SECONDS_PER_HOUR := 30.0  # Real seconds per game hour: the day, seven till dusk, is five and a half minutes

var save_file_path := "user://save.json"

var credits := 0
var upgrades: Dictionary = {}  # Upgrade id -> tiers bought (see Upgrades)
var reel_tier: int:  # 1 is the starter reel; heavy fish need 2 or more
	get:
		return Upgrades.level(upgrades, "reel") + 1
	set(value):
		if value > 1:
			upgrades["reel"] = value - 1
		else:
			upgrades.erase("reel")  # The starter reel isn't an upgrade, so a save doesn't change shape on loading
var tank: Array = []  # [{id, weight}] fish living in the aquarium tank
var released_last := false  # The last catch went back in the water because the cooler was full
var hour := DAY_START_HOUR
var day := 1
var night_site := ""  # The site the barge is moored at for tonight, or "" (not saved: a night restarts at dusk)
var night_dive: DiveSession = null  # Tonight's dive at night_site, or null (not saved, like the night)
var dives_done := 0  # Nights whose dive was hauled to the end
var last_dive_snapped := false  # A line snapped on the last night dived to the end
var word_bank: Array = []  # [{word, kind, source}] words landed for the deduce boards (plan row X1)
var _word_kinds: Dictionary = {}  # word -> kind, read from data/word_kinds.json on the first landing
var jobs: Dictionary = {}  # job id -> its progress (plan row X4)
var old_save_found := false  # The save on disk is from before SAVE_VERSION, so it wasn't loaded
var relay_played: Array = []  # Relay script ids heard to the end, so they aren't offered again
var relay_played_days: Dictionary = {}  # Relay script id -> the day it was heard (optional v3 key)
var hints_seen: Array = []  # Onboarding hints already shown (optional v3 key)
var dive_found: Dictionary = {}  # site -> record id -> words still redacted, saved so a landed record stays landed
var cooler: Array = []  # [{id, weight}] fish caught but not yet sold
var haul: Array = []  # [{name, worth, fetched, condition}] salvage brought home but not yet sold (optional v3 key)
var treasures: Dictionary = {}  # Treasure id -> Treasures.ABOARD or HOME (optional v4 key)
var kinds: Array = []  # Names of the kinds of salvage ever brought home (optional v4 key)
var caught: Dictionary = {}  # id -> {count, best}
var flags: Dictionary = {}
var talked_to: Dictionary = {}
var bait: Dictionary = {}  # bait id -> how many left (a lure counts 1 and is never used up)
var current_bait := Bait.DEFAULT
var friendship: Dictionary = {}  # local -> points
var gifted_day: Dictionary = {}  # local -> the day you last gave them a gift
var hearts_rewarded: Dictionary = {}  # local -> the highest heart level whose reward was given

func _ready() -> void:
	load_from_disk()

func reset() -> void:
	credits = 0
	upgrades = {}
	tank = []
	released_last = false
	hour = DAY_START_HOUR
	day = 1
	night_site = ""
	night_dive = null
	dive_found = {}
	dives_done = 0
	last_dive_snapped = false
	relay_played = []
	relay_played_days = {}
	hints_seen = []
	word_bank = []
	jobs = {}
	cooler = []
	haul = []
	treasures = {}
	kinds = []
	caught = {}
	flags = {}
	talked_to = {}
	bait = {}
	current_bait = Bait.DEFAULT
	friendship = {}
	gifted_day = {}
	hearts_rewarded = {}
	changed.emit()

func has_save() -> bool:
	return FileAccess.file_exists(save_file_path)

# A save there is and that this version can load
func can_continue() -> bool:
	return has_save() and not old_save_found

# Where an old save is copied before a new game writes over it
func old_save_path() -> String:
	return save_file_path.get_basename() + "_old.json"

# Copies an old save aside so a new game doesn't destroy it; returns where it went, or "" if there was none
func keep_old_save() -> String:
	if not old_save_found or not has_save():
		return ""
	var backup := old_save_path()
	DirAccess.copy_absolute(save_file_path, backup)
	old_save_found = false
	return backup

# The last good save, kept each time a new one is written; read when the save itself won't parse
func backup_path() -> String:
	return save_file_path + ".bak"

# Where a confirmed new game puts the save it replaces
func previous_save_path() -> String:
	return save_file_path.get_basename() + "_previous.json"

# Copies the save aside before a new game writes over it; returns where it went, or "" if there was none
func keep_previous_save() -> String:
	if not has_save():
		return ""
	var kept := previous_save_path()
	DirAccess.copy_absolute(save_file_path, kept)
	return kept

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION, "credits": credits, "upgrades": upgrades, "tank": tank, "hour": hour, "day": day, "cooler": cooler, "haul": haul, "treasures": treasures, "kinds": kinds,
		"caught": caught, "flags": flags,
		"talked_to": talked_to, "bait": bait, "current_bait": current_bait, "friendship": friendship,
		"gifted_day": gifted_day, "hearts_rewarded": hearts_rewarded,
		"dive_found": dive_found, "dives_done": dives_done, "last_dive_snapped": last_dive_snapped, "relay_played": relay_played, "relay_played_days": relay_played_days, "hints_seen": hints_seen,
		"word_bank": word_bank, "jobs": jobs,
	}

# Writes a whole new file beside the save, then swaps it in, so losing power mid-write (a Deck's battery running
# out) loses the last action, not the save. The save it replaces is kept as the backup.
func save() -> void:
	var temp_path := save_file_path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_error("Couldn't write the save (%s): %s" % [temp_path, error_string(FileAccess.get_open_error())])
		return
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	var live := ProjectSettings.globalize_path(save_file_path)
	if has_save():
		DirAccess.copy_absolute(live, ProjectSettings.globalize_path(backup_path()))
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(temp_path), live)
	if err != OK:
		push_error("Couldn't swap in the new save: %s" % error_string(err))

# A save file's contents, or null if it's missing or won't parse
func _read_save_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if typeof(data) == TYPE_DICTIONARY else null

func load_from_disk() -> void:
	reset()
	old_save_found = false
	if not has_save():
		return
	var data: Variant = _read_save_file(save_file_path)
	if data == null:
		data = _read_save_file(backup_path())
		if data == null:
			push_warning("Save file unreadable and no good backup, starting fresh")
			return
		push_warning("Save file unreadable, loaded the backup (%s)" % backup_path())
	if int(data.get("version", 0)) < SAVE_VERSION:
		data = SaveMigration.migrate(data, SAVE_VERSION)
		if data.is_empty():
			old_save_found = true  # The title offers a new game instead, keeping a copy of this one
			changed.emit()
			return
	credits = int(data.get("credits", 0))
	var saved_upgrades: Dictionary = data.get("upgrades", {})
	for id: String in saved_upgrades:
		upgrades[id] = int(saved_upgrades[id])
	tank = data.get("tank", [])
	hour = float(data.get("hour", DAY_START_HOUR))
	if Clock.phase(hour, "") != Clock.Phase.DAY:
		hour = Clock.DUSK_START  # Saved during the night, which isn't saved: wake at dusk and choose the site again
	day = int(data.get("day", 1))
	dive_found = data.get("dive_found", {})
	word_bank = data.get("word_bank", [])
	jobs = data.get("jobs", {})
	dives_done = int(data.get("dives_done", 0))
	last_dive_snapped = bool(data.get("last_dive_snapped", false))
	relay_played = data.get("relay_played", [])
	relay_played_days = {}
	# A save from before onboarding that's under way has already met every first time
	var under_way: bool = int(data.get("day", 1)) > 1 or not data.get("jobs", {}).is_empty()
	hints_seen = data.get("hints_seen", Onboarding.HINTS.keys() if under_way else [])
	var saved_days: Dictionary = data.get("relay_played_days", {})
	for script_id: String in saved_days:
		relay_played_days[script_id] = int(saved_days[script_id])
	cooler = data.get("cooler", [])
	haul = data.get("haul", [])
	treasures = data.get("treasures", {})
	kinds = data.get("kinds", [])
	caught = data.get("caught", {})
	flags = data.get("flags", {})
	talked_to = data.get("talked_to", {})
	bait = data.get("bait", {})
	current_bait = str(data.get("current_bait", Bait.DEFAULT))
	friendship = data.get("friendship", {})
	gifted_day = data.get("gifted_day", {})
	hearts_rewarded = data.get("hearts_rewarded", {})
	# JSON reads every number back as a float: put the counts back to whole numbers
	for id: String in caught:
		caught[id].count = int(caught[id].count)
	for find: Dictionary in haul:
		find.worth = int(find.worth)
		find.fetched = int(find.fetched)
	for d: Dictionary in [bait, friendship, gifted_day, hearts_rewarded]:
		for k: String in d:
			d[k] = int(d[k])
	if not has_bait(current_bait):
		current_bait = Bait.DEFAULT
	changed.emit()

# --- Clock ---

func advance_time(seconds: float) -> void:
	hour = Clock.advance(hour, seconds, phase())

func phase() -> Clock.Phase:
	return Clock.phase(hour, night_site)

# Tonight's dive, if the barge is at tonight's site; the rest of the ward is free to roam but has nothing to haul
func dive_at(spot: String) -> DiveSession:
	return night_dive if spot != "" and spot == night_site else null

# Moors for the night at a site: the night begins. The dive hauls only records in play (not held back for a job
# still to be offered) and within the winch's reach.
func start_night(site: String) -> void:
	night_site = site
	var seed_value := randi_range(1, 2147483646)  # Park-Miller wants a seed in 1 .. 2^31 - 2
	var pool := Upgrades.records_in_reach(JobBook.pool_in_play(
		DiveSession.with_first_haul_records(DiveSession.site_pool(site), dive_found), jobs), upgrades)
	night_dive = DiveSession.new(site, pool, dive_found.get(site, {}), HAULS_A_NIGHT, "normal",
		HaulSim.ParkMiller.new(seed_value))
	hour = Clock.NIGHT_START
	changed.emit()

# A job offered to the player (over the relay) opens in the job book. Unknown ids are refused, so a typo in the
# relay data can't put a nameless job in the save.
func offer_job(job_id: String) -> bool:
	if not JobBook.job_ids().has(job_id):
		push_error("GameState: no job called '%s' to offer" % job_id)
		return false
	JobBook.open_job(jobs, job_id)
	changed.emit()
	save()
	return true

# The board writes its words straight into the job book, so this says so and saves
func keep_board_progress() -> void:
	changed.emit()
	save()

# What a haul tonight brought up: salvage pays (Hex buys it over the wire), the site remembers what's been found,
# the record's underlined words go in the word bank, and a job record opens its job
func record_landing(landing: Dictionary) -> void:
	credits += int(landing.get("credits", 0))
	if _word_kinds.is_empty():
		_word_kinds = WordBank.load_kinds()
	WordBank.add_landing(word_bank, landing, _word_kinds)
	var answers_job := JobBook.job_for_record(landing.get("record_id", "")) if not landing.get("lost", false) else ""
	if answers_job != "":
		JobBook.open_job(jobs, answers_job)  # Records lead to jobs: no quest-giver needed
	if night_dive != null:
		dive_found[night_dive.site] = night_dive.found.duplicate(true)
		if night_dive.is_over():
			dives_done += 1
			last_dive_snapped = night_dive.landings.any(func(tonight: Dictionary) -> bool: return tonight.lost)
	changed.emit()
	save()  # Like a catch: what a haul brought up is kept at once

# What the relay's "only_if" steps may ask about the game
func relay_flags() -> Dictionary:
	return {RelayScripts.FLAG_LAST_DIVE_SNAPPED: last_dive_snapped}

# An onboarding hint the first time its moment comes, and "" after that (or for a moment with none)
func take_hint(moment: String) -> String:
	if moment in hints_seen or not Onboarding.HINTS.has(moment):
		return ""
	hints_seen.append(moment)
	save()  # Seen is seen, even if the game is quit before the next save
	return Onboarding.HINTS[moment]

func mark_relay_played(script_id: String) -> void:
	if not script_id in relay_played:
		relay_played.append(script_id)
		relay_played_days[script_id] = day
	save()

func is_night() -> bool:
	return FishDb.is_night(hour)

func season() -> String:
	return Calendar.season(day)

func weather() -> String:
	return Calendar.weather(day)

func conditions() -> Dictionary:
	return Calendar.conditions(day)

# Rest on the barge: by day until dusk; at dusk (skipping the night) or after the night until the next morning
func rest_target() -> Dictionary:
	return Clock.rest_target(day, phase())

# Returns when you wake: "dusk" or "morning"
func rest() -> String:
	var to := rest_target()
	hour = float(to.hour)
	day = int(to.day)
	night_site = ""
	night_dive = null
	changed.emit()
	return "morning" if to.hour == int(Clock.DAY_START) else "dusk"

# Casting off from Home starts the night, whatever the hour
func cast_off() -> void:
	hour = Clock.DUSK_START
	changed.emit()

# A night out hauling ends: the finds come home, the morning comes and both are saved together. False by day.
func come_home_with(finds: Array) -> bool:
	if phase() == Clock.Phase.DAY:
		return false
	for find: Dictionary in finds:
		if find.get("treasure", "") == "":
			haul.append(find)
		else:
			treasures[find.treasure] = Treasures.ABOARD
			continue
		if find.name not in kinds:
			kinds.append(find.name)
	if not finds.is_empty():
		flags[HAS_HAULED] = true
	rest()
	save()
	return true

# Until you've brought something home
func is_first_night() -> bool:
	return not flag(HAS_HAULED)

func hand_over(treasure: String) -> void:
	treasures[treasure] = Treasures.HOME
	changed.emit()

func haul_value() -> int:
	return haul.reduce(func(sum: int, find: Dictionary) -> int: return sum + int(find.fetched), 0)

func sell_haul() -> int:
	var total := haul_value()
	credits += total
	haul = []
	changed.emit()
	return total

func clock_text() -> String:
	var h := int(hour)
	@warning_ignore("integer_division")
	var m := int((hour - h) * 60.0) / 10 * 10
	return "Day %d  %02d:%02d" % [day, h, m]

# --- Fishing ---

# Records a catch. Returns true the first time this kind is caught.
func record_catch(id: String, weight: float) -> bool:
	var fish := FishDb.get_fish(id)
	var is_new := not caught.has(id)
	var entry: Dictionary = caught.get(id, {"count": 0, "best": 0.0})
	entry.count += 1
	entry.best = maxf(entry.best, weight)
	caught[id] = entry
	released_last = false
	if fish.get("kind") == "fish" and fish.get("value", 0) > 0:
		if cooler_full():
			released_last = true
		else:
			cooler.append({"id": id, "weight": weight})
	changed.emit()
	return is_new

# Lands a catch: logs it, and works out what it means for records and quality.
# Returns {is_new, record, stars, old_best}.
func land_catch(id: String, weight: float) -> Dictionary:
	var fish := FishDb.get_fish(id)
	var old_best: float = caught.get(id, {}).get("best", 0.0)
	var had := caught.has(id)
	var is_new := record_catch(id, weight)
	var stars := FishDb.stars(fish, weight)
	changed.emit()
	return {
		"is_new": is_new, "record": had and fish.get("kind") == "fish" and weight > old_best, "old_best": old_best,
		"stars": stars,
	}

# Everything that changes what Rui pays: how fresh the cooler keeps the catch, and the Lantern Night market on the
# last day of a season
func price_multiplier() -> float:
	var m := Upgrades.price_scale(upgrades)
	if Calendar.is_festival(day):
		m += 0.25
	return m

func sale_price(item: Dictionary) -> int:
	return roundi(FishDb.price(FishDb.get_fish(item.id), item.weight) * price_multiplier())

func cooler_value() -> int:
	var total := 0
	for item: Dictionary in cooler:
		total += sale_price(item)
	return total

func sell_cooler() -> int:
	var total := cooler_value()
	credits += total
	cooler = []
	changed.emit()
	return total

func cooler_slots() -> int:
	return Upgrades.cooler_slots(upgrades)

func cooler_full() -> bool:
	return cooler.size() >= cooler_slots()

# --- Upgrades ---

# Buys the next tier of an upgrade, or a piece of decor. False if it's maxed out or too dear.
func buy(id: String) -> bool:
	if not Upgrades.can_buy(upgrades, id, credits):
		return false
	credits -= Upgrades.cost(upgrades, id)
	upgrades[id] = Upgrades.level(upgrades, id) + 1
	changed.emit()
	return true

# --- Bait ---

func has_bait(id: String) -> bool:
	return id == Bait.DEFAULT or bait.get(id, 0) > 0

func owned_baits() -> Array:
	return Bait.ORDER.filter(func(id: String) -> bool: return has_bait(id))

# Cycles the bait on the hook through what you own; returns the new bait
func cycle_bait(step: int) -> String:
	var owned := owned_baits()
	var i := maxi(owned.find(current_bait), 0)
	current_bait = owned[wrapi(i + step, 0, owned.size())]
	changed.emit()
	return current_bait

func bait_price(id: String) -> int:
	var p: int = Bait.info(id).price
	if Locals.hearts(friendship.get("rui", 0)) >= 1:
		p = roundi(p * 0.9)  # Rui's family price
	return p

func buy_bait(id: String) -> bool:
	var info := Bait.info(id)
	if id == Bait.DEFAULT or credits < bait_price(id) or (info.lure and has_bait(id)):
		return false
	credits -= bait_price(id)
	add_bait(id, info.pack)
	return true

func add_bait(id: String, count: int) -> void:
	if Bait.is_lure(id):
		bait[id] = 1
	else:
		bait[id] = bait.get(id, 0) + count
	changed.emit()

# One cast's worth of the bait on the hook. Worms and lures are never used up; when a bait runs out you're back
# on worms.
func use_bait() -> void:
	if current_bait == Bait.DEFAULT or Bait.is_lure(current_bait):
		return
	bait[current_bait] = maxi(bait.get(current_bait, 0) - 1, 0)
	if bait[current_bait] == 0:
		bait.erase(current_bait)
		current_bait = Bait.DEFAULT
	changed.emit()

# --- Friendship ---

func hearts(local: String) -> int:
	return Locals.hearts(friendship.get(local, 0))

func can_gift(local: String) -> bool:
	return gifted_day.get(local, 0) != day

# Gives a fish from the cooler. Returns {taste, points, rewards: [{text, bait?, count?, credits?}]} or {} if
# not allowed today.
func give_gift(local: String, cooler_index: int) -> Dictionary:
	if not can_gift(local) or cooler_index < 0 or cooler_index >= cooler.size():
		return {}
	var item: Dictionary = cooler[cooler_index]
	var fish := FishDb.get_fish(item.id)
	cooler.remove_at(cooler_index)
	gifted_day[local] = day
	var points := Locals.gift_points(local, fish, item.weight)
	var rewards := add_friendship(local, points)
	return {"taste": Locals.taste(local, item.id), "points": points, "rewards": rewards}

# Adds friendship and hands over any heart rewards newly reached. Returns those rewards.
func add_friendship(local: String, points: int) -> Array:
	friendship[local] = mini(friendship.get(local, 0) + points, Locals.HEART * Locals.MAX_HEARTS)
	var rewards := []
	var h := hearts(local)
	var given: int = hearts_rewarded.get(local, 0)
	var table: Dictionary = Locals.HEART_REWARDS.get(local, {})
	for level in range(given + 1, h + 1):
		if table.has(level):
			var r: Dictionary = table[level]
			if r.has("bait"):
				add_bait(r.bait, r.count)
			if r.has("credits"):
				credits += r.credits
			rewards.append(r)
	hearts_rewarded[local] = maxi(given, h)
	changed.emit()
	return rewards

func owns(id: String) -> bool:
	return Upgrades.level(upgrades, id) > 0

func buy_reel_upgrade() -> bool:
	return buy("reel")

# --- The tank ---

func tank_slots() -> int:
	return Upgrades.tank_slots(upgrades)

# Moves a fish from the cooler into the tank
func stock_tank(cooler_index: int) -> bool:
	if tank.size() >= tank_slots() or cooler_index < 0 or cooler_index >= cooler.size():
		return false
	tank.append(cooler.pop_at(cooler_index))
	changed.emit()
	return true

# Lets a fish from the tank go back into the canal
func release_from_tank(index: int) -> bool:
	if index < 0 or index >= tank.size():
		return false
	tank.remove_at(index)
	changed.emit()
	return true

# --- Story ---

# Performs what a story beat changes (see StoryEffect), in order
func apply_story_effects(effects: Array) -> void:
	for effect: Dictionary in effects:
		match effect.effect:
			StoryEffect.MEET:
				talked_to[effect.local] = true
				changed.emit()
			StoryEffect.SET_FLAG:
				set_flag(effect.flag)
			StoryEffect.PAY:
				credits += int(effect.credits)
				changed.emit()
			StoryEffect.CLOSE_JOB:
				JobBook.close_job(jobs, effect.job)
				changed.emit()
			StoryEffect.OPEN_JOB:
				JobBook.open_job(jobs, effect.job)
				changed.emit()
			_:
				push_error("Unknown story effect: %s" % effect)

func set_flag(id: String, value := true) -> void:
	flags[id] = value
	changed.emit()

func flag(id: String) -> bool:
	return flags.get(id, false)

func species_total() -> int:
	var n := 0
	for fish: Dictionary in FishDb.all():
		if fish.kind == "fish":
			n += 1
	return n

func species_caught() -> int:
	var n := 0
	for id: String in caught:
		if FishDb.get_fish(id).get("kind") == "fish":
			n += 1
	return n
