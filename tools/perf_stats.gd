class_name PerfStats
extends RefCounted
# One leg of the perf probe's frames: frame rate, the 1% low, draw calls, triangles, VRAM, and the time the CPU and GPU spend drawing, and whether they meet a budget.

const DECK_BUDGET := {"average": 40.0, "one_percent_low": 33.0}  # At 800p on the Deck preset
const STEAM_MACHINE_BUDGET := {"average": 60.0}
const SUMMARY_HEADER := "leg,frames,average_fps,one_percent_low_fps,average_draw_calls,peak_vram_mb,average_triangles,peak_triangles,average_cpu_ms,average_gpu_ms"

var frame_seconds: Array[float] = []
var draw_calls: Array[int] = []
var vram_bytes: Array[int] = []
var triangles: Array[int] = []
var cpu_ms: Array[float] = []
var gpu_ms: Array[float] = []

# The engine keeps reporting the last time a view that's stopped drawing took
static func draws_every_frame(view: Viewport) -> bool:
	return not view is SubViewport or (view as SubViewport).render_target_update_mode not in [SubViewport.UPDATE_DISABLED, SubViewport.UPDATE_ONCE]

static func combined(legs: Array) -> PerfStats:
	var all := PerfStats.new()
	for leg: PerfStats in legs:
		all.frame_seconds.append_array(leg.frame_seconds)
		all.draw_calls.append_array(leg.draw_calls)
		all.vram_bytes.append_array(leg.vram_bytes)
		all.triangles.append_array(leg.triangles)
		all.cpu_ms.append_array(leg.cpu_ms)
		all.gpu_ms.append_array(leg.gpu_ms)
	return all

func add(seconds: float, calls: int, vram: int, drawn := 0, cpu := 0.0, gpu := 0.0) -> void:
	frame_seconds.append(seconds)
	draw_calls.append(calls)
	vram_bytes.append(vram)
	triangles.append(drawn)
	cpu_ms.append(cpu)
	gpu_ms.append(gpu)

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
	return _mean(draw_calls)

func average_triangles() -> float:
	return _mean(triangles)

func peak_triangles() -> int:
	return triangles.max() if not triangles.is_empty() else 0

func average_cpu_ms() -> float:
	return _mean(cpu_ms)

func average_gpu_ms() -> float:
	return _mean(gpu_ms)

func peak_vram_mb() -> float:
	return (vram_bytes.max() if not vram_bytes.is_empty() else 0) / (1024.0 * 1024.0)

func meets(budget: Dictionary) -> bool:
	if frame_seconds.is_empty():
		return false
	return average_fps() >= budget.get("average", 0.0) and one_percent_low_fps() >= budget.get("one_percent_low", 0.0)

func summary_row(leg: String) -> String:
	return "%s,%d,%.1f,%.1f,%d,%.1f,%d,%d,%.2f,%.2f" % [leg, frame_count(), average_fps(), one_percent_low_fps(), roundi(average_draw_calls()), peak_vram_mb(),
		roundi(average_triangles()), peak_triangles(), average_cpu_ms(), average_gpu_ms()]

func _mean(values: Array) -> float:
	return _sum(values) / values.size() if not values.is_empty() else 0.0

func _sum(values: Array) -> float:
	var total := 0.0
	for value: float in values:
		total += value
	return total
