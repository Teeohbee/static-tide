class_name WardRng
extends RefCounted
# The reference's own random sequence (mulberry32), so the rebuilt ward wobbles exactly as it does

const MASK := 0xffffffff

var _state := 0

func _init(seed_value: int) -> void:
	_state = seed_value & MASK

func next() -> float:
	_state = (_state + 0x6d2b79f5) & MASK
	var t := ((_state ^ (_state >> 15)) * (1 | _state)) & MASK
	t = ((t + (((t ^ (t >> 7)) * (61 | t)) & MASK)) & MASK) ^ t
	return float((t ^ (t >> 14)) & MASK) / 4294967296.0

func pick(options: Array) -> Variant:
	return options[int(next() * options.size())]
