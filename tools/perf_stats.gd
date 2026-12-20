class_name PerfStats
extends RefCounted
# One leg of the perf probe's frames: frame rate, the 1% low, draw calls and VRAM, and whether they meet a budget.

const DECK_BUDGET := {"average": 40.0, "one_percent_low": 33.0}  # At 800p on the Deck preset
const STEAM_MACHINE_BUDGET := {"average": 60.0}
const SUMMARY_HEADER := "leg,frames,average_fps,one_percent_low_fps,average_draw_calls,peak_vram_mb"

var frame_seconds: Array[float] = []
var draw_calls: Array[int] = []
var vram_bytes: Array[int] = []

static func combined(legs: Array) -> PerfStats:
	var all := PerfStats.new()
	for leg: PerfStats in legs:
		all.frame_seconds.append_array(leg.frame_seconds)
		all.draw_calls.append_array(leg.draw_calls)
		all.vram_bytes.append_array(leg.vram_bytes)
	return all

func add(seconds: float, calls: int, vram: int) -> void:
	frame_seconds.append(seconds)
	draw_calls.append(calls)
	vram_bytes.append(vram)

func frame_count() -> int:
	return frame_seconds.size()

func average_fps() -> float:
	var total := _sum(frame_seconds)
	return frame_count() / total if total > 0.0 else 0.0

func one_percent_low_fps() -> float:
	if frame_seconds.is_empty():
		return 0.0
	var slowest_first := frame_seconds.duplicate()
	slowest_first.sort()
	slowest_first.reverse()
	@warning_ignore("integer_division")
	var worst := slowest_first.slice(0, maxi(1, frame_count() / 100))
	return worst.size() / _sum(worst)

func average_draw_calls() -> float:
	if draw_calls.is_empty():
		return 0.0
	var total := 0
	for calls in draw_calls:
		total += calls
	return float(total) / draw_calls.size()

func peak_vram_mb() -> float:
	return (vram_bytes.max() if not vram_bytes.is_empty() else 0) / (1024.0 * 1024.0)

func meets(budget: Dictionary) -> bool:
	if frame_seconds.is_empty():
		return false
	return average_fps() >= budget.get("average", 0.0) and one_percent_low_fps() >= budget.get("one_percent_low", 0.0)

func summary_row(leg: String) -> String:
	return "%s,%d,%.1f,%.1f,%d,%.1f" % [leg, frame_count(), average_fps(), one_percent_low_fps(), roundi(average_draw_calls()), peak_vram_mb()]

func _sum(values: Array) -> float:
	var total := 0.0
	for value: float in values:
		total += value
	return total
