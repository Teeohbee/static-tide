class_name Passage
extends RefCounted
# The tug's way in or out while you watch: where she is, which way she heads and how fast. No nodes.

const FADES := 0.9  # Seconds, the last of them, while the screen goes dark on the way out

var seconds: float
var time := 0.0
var _from: Vector3
var _to: Vector3
var _sets_off := Vector3.ZERO
var _ends_up := Vector3.ZERO
var _comes_in: bool  # Slowing to a stop, rather than pulling away from one

func _init(from: Vector3, from_heading: float, to: Vector3, to_heading: float, takes: float, comes_in: bool) -> void:
	_from = from
	_to = to
	seconds = takes
	_comes_in = comes_in
	var bends := from.distance_to(to)
	_sets_off = Vector3(-sin(from_heading), 0, -cos(from_heading)) * bends
	_ends_up = Vector3(-sin(to_heading), 0, -cos(to_heading)) * bends

func step(delta: float) -> void:
	time = minf(time + delta, seconds)

func skip() -> void:
	time = seconds

func is_over() -> bool:
	return time >= seconds

func is_fading() -> bool:
	return time >= seconds - FADES

func share() -> float:
	var t := time / seconds
	return 1.0 - pow(1.0 - t, 2.0) if _comes_in else t * t

func at() -> Vector3:
	return _from.bezier_interpolate(_from + _sets_off / 3.0, _to - _ends_up / 3.0, _to, share())

func heading() -> float:
	var ahead := _from.bezier_derivative(_from + _sets_off / 3.0, _to - _ends_up / 3.0, _to, share())
	return atan2(-ahead.x, -ahead.z)

func velocity() -> Vector3:
	var t := time / seconds
	var quickness := 2.0 * (1.0 - t if _comes_in else t) / seconds
	return _from.bezier_derivative(_from + _sets_off / 3.0, _to - _ends_up / 3.0, _to, share()) * quickness
