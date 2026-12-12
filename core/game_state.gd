extends Node
# Everything that is saved: credits, the cooler of unsold fish, the fish log, gear, the clock and story flags.

signal changed

const REEL_UPGRADE_COST := 250
const DAY_START_HOUR := 18.0  # A new game opens at dusk, as the signs come on
const SECONDS_PER_HOUR := 30.0  # Real seconds per game hour: a full day is twelve minutes

var save_file_path := "user://save.json"

var credits := 0
var reel_tier := 1
var hour := DAY_START_HOUR
var day := 1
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
	reel_tier = 1
	hour = DAY_START_HOUR
	day = 1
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

func to_dict() -> Dictionary:
	return {
		"version": 1, "credits": credits, "reel_tier": reel_tier, "hour": hour, "day": day, "cooler": cooler,
		"caught": caught, "decoded": decoded, "flags": flags, "casts_without_shard": casts_without_shard,
		"talked_to": talked_to, "bait": bait, "current_bait": current_bait, "xp": xp, "friendship": friendship,
		"gifted_day": gifted_day, "hearts_rewarded": hearts_rewarded, "order": order, "order_day": order_day,
		"orders_filled": orders_filled,
	}

func save() -> void:
	var file := FileAccess.open(save_file_path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(to_dict(), "\t"))

func load_from_disk() -> void:
	reset()
	if not has_save():
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_file_path))
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Save file unreadable, starting fresh")
		return
	credits = int(data.get("credits", 0))
	reel_tier = int(data.get("reel_tier", 1))
	hour = float(data.get("hour", DAY_START_HOUR))
	day = int(data.get("day", 1))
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
	hour += seconds / SECONDS_PER_HOUR
	while hour >= 24.0:
		hour -= 24.0
		day += 1

func is_night() -> bool:
	return FishDb.is_night(hour)

func season() -> String:
	return Calendar.season(day)

func weather() -> String:
	return Calendar.weather(day)

func conditions() -> Dictionary:
	return Calendar.conditions(day)

# Rest on the barge: through the day until the evening, or from late afternoon (and through the night) until
# the next morning, so a rest at the 18:00 start of a new game reaches daylight instead of 19:00
func rest_target() -> Dictionary:
	if hour >= 7.0 and hour < 17.0:
		return {"hour": 19, "day": day}
	return {"hour": 7, "day": day + 1 if hour >= 17.0 else day}

func rest() -> String:
	var to := rest_target()
	hour = float(to.hour)
	day = int(to.day)
	changed.emit()
	return "morning" if to.hour == 7 else "evening"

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
	if fish.get("kind") == "fish" and fish.get("value", 0) > 0:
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

func buy_reel_upgrade() -> bool:
	if reel_tier >= 2 or credits < REEL_UPGRADE_COST:
		return false
	credits -= REEL_UPGRADE_COST
	reel_tier = 2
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

# --- Story ---

func undecoded_shards() -> Array:
	var result := []
	for id in ["shard_1", "shard_2", "shard_3"]:
		if caught.has(id) and not decoded.has(id):
			result.append(id)
	return result

func decode(id: String) -> void:
	if not decoded.has(id):
		decoded.append(id)
	changed.emit()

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
