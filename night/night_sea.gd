class_name NightSea
extends RefCounted
# The swell: a few long waves running before the wind. night_sea.glslinc has the same sums, so the boat rides what is drawn.

const WIND := Vector2(0.954, 0.298)  # The way it blows: from Washline toward home
# Radians off the wind, metres from crest to crest, metres high at full swell, metres a second
const WAVES: Array[Vector4] = [Vector4(0.0, 54.0, 0.86, 7.6), Vector4(0.42, 35.0, 0.48, 6.2), Vector4(-0.55, 22.0, 0.25, 4.9), Vector4(1.0, 13.0, 0.09, 3.8)]
const SHARP := 0.22  # How far the crests are pinched and the troughs flattened
const LEE := Vector3(35.0, 210.0, 0.10)  # Home's shelter: from, to and what is left of the swell inside
const STORM_LEE := Vector2(25.0, 90.0)  # From and to, once the sea is up
const REEF := Vector3(25.0, 120.0, 0.45)  # The same for Washline, whose roofs break the sea
const SWELLS := {"clear": 0.0, "fog": 0.10, "sunset": 0.15, "drizzle": 0.24, "downpour": 0.45, "storm": 1.0}  # By Calendar.WEATHERS
const LIGHT := 0.24  # A light swell

var swell := 0.0  # 0 flat to 1 a storm
var time := 0.0
var gusts := NightGusts.new()
var _ways: Array[Vector4] = []  # Wave number x and z, radians a second, height

func _init() -> void:
	for wave in WAVES:
		var way := WIND.rotated(wave.x) * TAU / wave.y
		_ways.append(Vector4(way.x, way.y, way.length() * wave.w, wave.z))

static func shelter(p: Vector2, in_swell: float) -> float:
	var lee := Vector2(LEE.x, LEE.y).lerp(STORM_LEE, smoothstep(LIGHT, 1.0, in_swell))
	return lerpf(LEE.z, 1.0, smoothstep(lee.x, lee.y, p.length())) * lerpf(REEF.z, 1.0, smoothstep(REEF.x, REEF.y, p.distance_to(NightMap.LANTERN)))

func height(p: Vector2) -> float:
	if swell <= 0.0:
		return 0.0
	var sum := 0.0
	for way in _ways:
		var c := cos(way.x * p.x + way.y * p.y - way.z * time)
		sum += way.w * (c + SHARP * (2.0 * c * c - 1.0))
	return sum * swell * shelter(p, swell)
