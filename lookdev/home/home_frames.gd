class_name HomeFrames
extends RefCounted
# How long each frame took ashore and afloat, for reading off a Deck afterwards: user://frames/<when>.csv

const BIN := 0.25  # Milliseconds
const BINS := 1000
const STALLED := 1000.0  # Longer than this is the game put to sleep, not a slow frame
const SAVE_EVERY := 10.0  # Seconds
const SLOWEST := 0.01

var path := "user://frames/%s.csv" % Time.get_datetime_string_from_system().replace(":", "-")
var _parts := {}  # Name -> how many frames fell in each bin
var _took := {}  # Name -> milliseconds in all
var _until_save := SAVE_EVERY

func add(part: String, ms: float) -> void:
	if ms >= STALLED:
		return
	if not _parts.has(part):
		var bins := PackedInt32Array()
		bins.resize(BINS)
		_parts[part] = bins
		_took[part] = 0.0
	_parts[part][mini(int(ms / BIN), BINS - 1)] += 1
	_took[part] += ms
	_until_save -= ms / 1000.0
	if _until_save <= 0.0:
		save()

func frames(part: String) -> int:
	var count := 0
	for n: int in _parts.get(part, PackedInt32Array()):
		count += n
	return count

func average_fps(part: String) -> float:
	return frames(part) * 1000.0 / _took[part]

# The rate over the slowest one in a hundred
func low_fps(part: String) -> float:
	var wanted := maxi(1, ceili(frames(part) * SLOWEST))
	var left := wanted
	var ms := 0.0
	for i in range(BINS - 1, -1, -1):
		var taken := mini(left, _parts[part][i])
		ms += taken * (i + 0.5) * BIN
		left -= taken
		if left == 0:
			break
	return wanted * 1000.0 / ms

func save() -> void:
	_until_save = SAVE_EVERY
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return
	file.store_line("part,frames,average fps,1% low fps")
	for part: String in _parts:
		file.store_line("%s,%d,%.1f,%.1f" % [part, frames(part), average_fps(part), low_fps(part)])

func parts() -> Array:
	return _parts.keys()
