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
	changed.emit()

func has_save() -> bool:
	return FileAccess.file_exists(save_file_path)

func to_dict() -> Dictionary:
	return {
		"version": 1, "credits": credits, "reel_tier": reel_tier, "hour": hour, "day": day, "cooler": cooler,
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
	reel_tier = int(data.get("reel_tier", 1))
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
	if fish.get("kind") == "fish" and fish.get("value", 0) > 0:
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

func buy_reel_upgrade() -> bool:
	if reel_tier >= 2 or credits < REEL_UPGRADE_COST:
		return false
	credits -= REEL_UPGRADE_COST
	reel_tier = 2
	changed.emit()
	return true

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
