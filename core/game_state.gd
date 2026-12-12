extends Node
# Everything that is saved: credits, the cooler of unsold fish, the fish log, gear and barge upgrades, the tank,
# the clock and story flags.

signal changed

const DAY_START_HOUR := 18.0  # A new game opens at dusk, as the signs come on
const SECONDS_PER_HOUR := 30.0  # Real seconds per game hour: a full day is twelve minutes

var save_file_path := "user://save.json"

var credits := 0
var upgrades: Dictionary = {}  # Upgrade id -> tiers bought (see Upgrades)
var reel_tier: int:  # 1 is the starter reel; heavy fish need 2 or more
	get:
		return Upgrades.level(upgrades, "reel") + 1
	set(value):
		upgrades["reel"] = maxi(value - 1, 0)
var tank: Array = []  # [{id, weight}] fish living in the aquarium tank
var tip_jar := 0.0  # Credits passers-by have left for the tank, waiting to be collected
var released_last := false  # The last catch went back in the water because the cooler was full
var hour := DAY_START_HOUR
var day := 1
var cooler: Array = []  # [{id, weight}] fish caught but not yet sold
var caught: Dictionary = {}  # id -> {count, best}
var decoded: Array = []  # Data shard ids Hex has read
var flags: Dictionary = {}
var casts_without_shard: Dictionary = {}  # spot -> casts since a waiting shard could have bitten
var talked_to: Dictionary = {}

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
	cooler = []
	caught = {}
	decoded = []
	flags = {}
	casts_without_shard = {}
	talked_to = {}
	changed.emit()

func has_save() -> bool:
	return FileAccess.file_exists(save_file_path)

func to_dict() -> Dictionary:
	return {
		"version": 2, "credits": credits, "upgrades": upgrades, "tank": tank, "tip_jar": tip_jar, "hour": hour, "day": day, "cooler": cooler,
		"caught": caught, "decoded": decoded, "flags": flags, "casts_without_shard": casts_without_shard,
		"talked_to": talked_to,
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
	var saved_upgrades: Dictionary = data.get("upgrades", {})
	for id in saved_upgrades:
		upgrades[id] = int(saved_upgrades[id])
	if not upgrades.has("reel"):
		reel_tier = int(data.get("reel_tier", 1))  # Saves from before upgrades kept only the reel
	tank = data.get("tank", [])
	tip_jar = float(data.get("tip_jar", 0.0))
	hour = float(data.get("hour", DAY_START_HOUR))
	day = int(data.get("day", 1))
	cooler = data.get("cooler", [])
	caught = data.get("caught", {})
	decoded = data.get("decoded", [])
	flags = data.get("flags", {})
	casts_without_shard = data.get("casts_without_shard", {})
	talked_to = data.get("talked_to", {})
	# JSON reads every number back as a float: put the counts back to whole numbers
	for id in caught:
		caught[id].count = int(caught[id].count)
	for spot in casts_without_shard:
		casts_without_shard[spot] = int(casts_without_shard[spot])
	changed.emit()

# --- Clock ---

func advance_time(seconds: float) -> void:
	hour += seconds / SECONDS_PER_HOUR
	while hour >= 24.0:
		hour -= 24.0
		day += 1
	# While you're out, people walking the quay stop at the tank and drop coins in the jar. Resting earns nothing.
	if not tank.is_empty():
		tip_jar += Upgrades.tank_tips(tank) * seconds / (SECONDS_PER_HOUR * 24.0)

func is_night() -> bool:
	return FishDb.is_night(hour)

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
	released_last = false
	if fish.get("kind") == "fish" and fish.get("value", 0) > 0:
		if cooler_full():
			released_last = true
		else:
			cooler.append({"id": id, "weight": weight})
	changed.emit()
	return is_new

func cooler_value() -> int:
	var total := 0
	for item in cooler:
		total += FishDb.price(FishDb.get_fish(item.id), item.weight)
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
