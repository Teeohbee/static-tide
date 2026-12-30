extends Node
# Everything that is saved: credits, unsold salvage, treasures, tug upgrades, the clock and flags.

signal changed

const DAY_START_HOUR := 18.0  # A new game opens at dusk, as the signs come on
const SAVE_VERSION := 4  # A bump adds its step to SaveMigration, or older saves start fresh
const HAS_HAULED := "has_hauled"

var save_file_path := "user://save.json"

var credits := 0
var upgrades: Dictionary = {}  # Upgrade id -> tiers bought (see Upgrades)
var hour := DAY_START_HOUR
var day := 1
var old_save_found := false  # The save on disk is from before SAVE_VERSION, so it wasn't loaded
var haul: Array = []  # [{name, worth, fetched, condition}] salvage brought home but not yet sold (optional v3 key)
var treasures: Dictionary = {}  # Treasure id -> Treasures.ABOARD or HOME (optional v4 key)
var kinds: Array = []  # Names of the kinds of salvage ever brought home (optional v4 key)
var flags: Dictionary = {}
var talked_to: Dictionary = {}

func _ready() -> void:
	load_from_disk()

func reset() -> void:
	credits = 0
	upgrades = {}
	hour = DAY_START_HOUR
	day = 1
	haul = []
	treasures = {}
	kinds = []
	flags = {}
	talked_to = {}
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
		"version": SAVE_VERSION, "credits": credits, "upgrades": upgrades, "hour": hour, "day": day, "haul": haul, "treasures": treasures, "kinds": kinds,
		"flags": flags, "talked_to": talked_to,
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
	hour = float(data.get("hour", DAY_START_HOUR))
	if phase() != Clock.Phase.DAY:
		hour = Clock.DUSK_START
	day = int(data.get("day", 1))
	haul = data.get("haul", [])
	treasures = data.get("treasures", {})
	kinds = data.get("kinds", [])
	flags = data.get("flags", {})
	talked_to = data.get("talked_to", {})
	# JSON reads every number back as a float: put the counts back to whole numbers
	for find: Dictionary in haul:
		find.worth = int(find.worth)
		find.fetched = int(find.fetched)
	changed.emit()

# --- Clock ---

func phase() -> Clock.Phase:
	return Clock.phase(hour)

func weather() -> String:
	return Calendar.weather(day)

# Rest on the barge: by day until dusk; at dusk (skipping the night) until the next morning
func rest_target() -> Dictionary:
	return Clock.rest_target(day, phase())

# Returns when you wake: "dusk" or "morning"
func rest() -> String:
	var to := rest_target()
	hour = float(to.hour)
	day = int(to.day)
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

# --- Flags ---

func set_flag(id: String, value := true) -> void:
	flags[id] = value
	changed.emit()

func flag(id: String) -> bool:
	return flags.get(id, false)
