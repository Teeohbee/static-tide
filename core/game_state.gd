extends Node
# Everything that is saved: credits, the cooler of unsold fish, the fish log, gear and barge upgrades, the tank,
# the clock and story flags.

signal changed

const DAY_START_HOUR := 18.0  # A new game opens at dusk, as the signs come on
const SAVE_VERSION := 3  # Night dives, the relay, jobs and words. Older saves aren't loaded: New game keeps a copy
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
var tip_jar := 0.0  # Credits passers-by have left for the tank, waiting to be collected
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
var dive_found: Dictionary = {}  # site -> record id -> words still redacted, saved so a landed record stays landed
var cooler: Array = []  # [{id, weight}] fish caught but not yet sold
var caught: Dictionary = {}  # id -> {count, best}
var decoded: Array = []  # Data shard ids Hex has read
var flags: Dictionary = {}
var casts_without_shard: Dictionary = {}  # spot -> casts since a waiting shard could have bitten
var talked_to: Dictionary = {}
var bait: Dictionary = {}  # bait id -> how many left (a lure counts 1 and is never used up)
var current_bait := Bait.DEFAULT
var xp := 0
var friendship: Dictionary = {}  # local -> points
var gifted_day: Dictionary = {}  # local -> the day you last gave them a gift
var hearts_rewarded: Dictionary = {}  # local -> the highest heart level whose reward was given
var order: Dictionary = {}  # Rui's current order (see Orders), empty when none is posted
var order_day := 0  # The day the board was last checked, so a lapsed order is replaced once a day
var orders_filled := 0

func _ready() -> void:
	load_from_disk()

func reset() -> void:
	credits = 0
	upgrades = {}
	tank = []
	tip_jar = 0.0
	released_last = false
	hour = DAY_START_HOUR
	day = 1
	night_site = ""
	night_dive = null
	dive_found = {}
	dives_done = 0
	last_dive_snapped = false
	relay_played = []
	word_bank = []
	jobs = {}
	cooler = []
	caught = {}
	decoded = []
	flags = {}
	casts_without_shard = {}
	talked_to = {}
	bait = {}
	current_bait = Bait.DEFAULT
	xp = 0
	friendship = {}
	gifted_day = {}
	hearts_rewarded = {}
	order = {}
	order_day = 0
	orders_filled = 0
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

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION, "credits": credits, "upgrades": upgrades, "tank": tank, "tip_jar": tip_jar, "hour": hour, "day": day, "cooler": cooler,
		"caught": caught, "decoded": decoded, "flags": flags, "casts_without_shard": casts_without_shard,
		"talked_to": talked_to, "bait": bait, "current_bait": current_bait, "xp": xp, "friendship": friendship,
		"gifted_day": gifted_day, "hearts_rewarded": hearts_rewarded, "order": order, "order_day": order_day,
		"orders_filled": orders_filled, "dive_found": dive_found, "dives_done": dives_done, "last_dive_snapped": last_dive_snapped, "relay_played": relay_played,
		"word_bank": word_bank, "jobs": jobs,
	}

func save() -> void:
	var file := FileAccess.open(save_file_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(to_dict(), "\t"))

func load_from_disk() -> void:
	reset()
	old_save_found = false
	if not has_save():
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_file_path))
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Save file unreadable, starting fresh")
		return
	if int(data.get("version", 0)) < SAVE_VERSION:
		old_save_found = true  # The title offers a new game instead, keeping a copy of this one
		changed.emit()
		return
	credits = int(data.get("credits", 0))
	var saved_upgrades: Dictionary = data.get("upgrades", {})
	for id in saved_upgrades:
		upgrades[id] = int(saved_upgrades[id])
	tank = data.get("tank", [])
	tip_jar = float(data.get("tip_jar", 0.0))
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
	cooler = data.get("cooler", [])
	caught = data.get("caught", {})
	decoded = data.get("decoded", [])
	flags = data.get("flags", {})
	casts_without_shard = data.get("casts_without_shard", {})
	talked_to = data.get("talked_to", {})
	bait = data.get("bait", {})
	current_bait = str(data.get("current_bait", Bait.DEFAULT))
	xp = int(data.get("xp", 0))
	friendship = data.get("friendship", {})
	gifted_day = data.get("gifted_day", {})
	hearts_rewarded = data.get("hearts_rewarded", {})
	order = data.get("order", {})
	order_day = int(data.get("order_day", 0))
	orders_filled = int(data.get("orders_filled", 0))
	# JSON reads every number back as a float: put the counts back to whole numbers
	for id in caught:
		caught[id].count = int(caught[id].count)
	for spot in casts_without_shard:
		casts_without_shard[spot] = int(casts_without_shard[spot])
	for d in [bait, friendship, gifted_day, hearts_rewarded]:
		for k in d:
			d[k] = int(d[k])
	if not order.is_empty():
		for k in ["min_stars", "due", "reward"]:
			order[k] = int(order[k])
	if not has_bait(current_bait):
		current_bait = Bait.DEFAULT
	changed.emit()

# --- Clock ---

func advance_time(seconds: float) -> void:
	var hour_before := hour
	hour = Clock.advance(hour, seconds, phase())
	# While you're out, people walking the quay stop at the tank and drop coins in the jar. They pay by the game
	# hours that pass, so resting, or waiting while the clock holds at dusk or before dawn, earns nothing.
	if not tank.is_empty():
		var hours_passed := fposmod(hour - hour_before, 24.0)
		tip_jar += Upgrades.tank_tips(tank) * hours_passed / 24.0

func phase() -> Clock.Phase:
	return Clock.phase(hour, night_site)

# Moors for the night at a site: the night begins
func start_night(site: String) -> void:
	night_site = site
	var seed_value := randi_range(1, 2147483646)  # Park-Miller wants a seed in 1 .. 2^31 - 2
	night_dive = DiveSession.new(site, DiveSession.site_pool(site), dive_found.get(site, {}), HAULS_A_NIGHT, "normal",
		HaulSim.ParkMiller.new(seed_value))
	hour = Clock.NIGHT_START
	changed.emit()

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

func mark_relay_played(script_id: String) -> void:
	if not script_id in relay_played:
		relay_played.append(script_id)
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

func clock_text() -> String:
	var h := int(hour)
	var m := int((hour - h) * 60.0) / 10 * 10
	return "Day %d  %02d:%02d" % [day, h, m]

# --- Fishing ---

func note_cast(spot: String, had_waiting_shard: bool, got_shard: bool) -> void:
	if got_shard or not had_waiting_shard:
		casts_without_shard[spot] = 0
	else:
		casts_without_shard[spot] = casts_without_shard.get(spot, 0) + 1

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

# Lands a catch: logs it, and works out what it means for records, quality and rank.
# Returns {is_new, record, stars, xp, rank_up, old_best}.
func land_catch(id: String, weight: float) -> Dictionary:
	var fish := FishDb.get_fish(id)
	var old_best: float = caught.get(id, {}).get("best", 0.0)
	var had := caught.has(id)
	var is_new := record_catch(id, weight)
	var stars := FishDb.stars(fish, weight)
	var gained := Angler.xp_for(fish, stars, is_new)
	var before := Angler.rank(xp)
	xp += gained
	changed.emit()
	return {
		"is_new": is_new, "record": had and fish.get("kind") == "fish" and weight > old_best, "old_best": old_best,
		"stars": stars, "xp": gained, "rank_up": Angler.rank(xp) > before,
	}

# Everything that changes what Rui pays: your rank, and the Lantern Night market on the last day of a season
func price_multiplier() -> float:
	var m := 1.0 + Angler.price_bonus(xp)
	if Calendar.is_festival(day):
		m += 0.25
	return m

func sale_price(item: Dictionary) -> int:
	return roundi(FishDb.price(FishDb.get_fish(item.id), item.weight) * price_multiplier())

func cooler_value() -> int:
	var total := 0
	for item in cooler:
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
	return Bait.ORDER.filter(func(id): return has_bait(id))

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

# --- Rui's orders ---

# Called when you visit Rui: a lapsed order comes down, and a new one goes up if the board is empty.
# Returns true if a new order was posted.
func refresh_order() -> bool:
	if not order.is_empty() and day > int(order.due):
		order = {}
	if order.is_empty() and order_day != day:
		order_day = day
		order = Orders.make(day, reel_tier)
		changed.emit()
		return not order.is_empty()
	return false

func can_fill_order() -> bool:
	return Orders.match_in(cooler, order) >= 0

# Hands over the fish. Returns {reward, rewards} (rewards being heart rewards), or {} if it can't be filled.
func fill_order() -> Dictionary:
	var i := Orders.match_in(cooler, order)
	if i < 0:
		return {}
	cooler.remove_at(i)
	var reward := int(order.reward)
	credits += reward
	order = {}
	orders_filled += 1
	var rewards := add_friendship("rui", Orders.FRIENDSHIP)
	return {"reward": reward, "rewards": rewards}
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

func tips_waiting() -> int:
	return int(tip_jar)

func empty_tip_jar() -> int:
	var total := tips_waiting()
	credits += total
	tip_jar -= total
	changed.emit()
	return total

# --- Story ---

func undecoded_shards() -> Array:
	var result := []
	for id in FishDb.shard_ids():
		if caught.has(id) and not decoded.has(id):
			result.append(id)
	return result

func decode(id: String) -> void:
	if not decoded.has(id):
		decoded.append(id)
	changed.emit()

# Performs what a story beat changes (see StoryEffect), in order
func apply_story_effects(effects: Array) -> void:
	for effect: Dictionary in effects:
		match effect.effect:
			StoryEffect.MEET:
				talked_to[effect.local] = true
				changed.emit()
			StoryEffect.SET_FLAG:
				set_flag(effect.flag)
			StoryEffect.DECODE:
				decode(effect.shard)
			StoryEffect.PAY:
				credits += int(effect.credits)
				changed.emit()
			StoryEffect.CLOSE_JOB:
				JobBook.close_job(jobs, effect.job)
				changed.emit()
			_:
				push_error("Unknown story effect: %s" % effect)

func set_flag(flag: String, value := true) -> void:
	flags[flag] = value
	changed.emit()

func flag(name: String) -> bool:
	return flags.get(name, false)

func species_total() -> int:
	var n := 0
	for fish in FishDb.all():
		if fish.kind == "fish":
			n += 1
	return n

func species_caught() -> int:
	var n := 0
	for id in caught:
		if FishDb.get_fish(id).get("kind") == "fish":
			n += 1
	return n
