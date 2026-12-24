class_name NightSea
extends RefCounted
# The swell: a few long waves running before the wind. night_sea.glslinc has the same sums, so the boat rides what is drawn.

const WIND := Vector2(0.954, 0.298)  # The way it blows: from Washline toward home
# Radians off the wind, metres from crest to crest, metres high at full swell, metres a second
const WAVES: Array[Vector4] = [Vector4(0.0, 54.0, 0.62, 7.6), Vector4(0.42, 35.0, 0.36, 6.2), Vector4(-0.55, 22.0, 0.20, 4.9), Vector4(1.0, 13.0, 0.08, 3.8)]
const SHARP := 0.22  # How far the crests are pinched and the troughs flattened
const HIGHEST := 1.55  # Metres, at full swell
const LEE := Vector3(35.0, 210.0, 0.10)  # Home's shelter: from, to and what is left of the swell inside
const REEF := Vector3(25.0, 120.0, 0.45)  # The same for Washline, whose roofs break the sea
const GUST_EVERY := 190.0  # Metres between gusts
const GUST_SPEED := 15.0

var swell := 0.0  # 0 flat to 1 a storm
var gusts := 0.0  # 0 none to 1 a storm's
var time := 0.0
var _ways: Array[Vector4] = []  # Wave number x and z, radians a second, height

func _init() -> void:
	for wave in WAVES:
		var way := WIND.rotated(wave.x) * TAU / wave.y
		_ways.append(Vector4(way.x, way.y, way.length() * wave.w, wave.z))

static func shelter(p: Vector2) -> float:
	return lerpf(LEE.z, 1.0, smoothstep(LEE.x, LEE.y, p.length())) * lerpf(REEF.z, 1.0, smoothstep(REEF.x, REEF.y, p.distance_to(NightMap.LANTERN)))

func height(p: Vector2) -> float:
	if swell <= 0.0:
		return 0.0
	var sum := 0.0
	for way in _ways:
		var c := cos(way.x * p.x + way.y * p.y - way.z * time)
		sum += way.w * (c + SHARP * (2.0 * c * c - 1.0))
	return sum * swell * shelter(p)

# How hard the gusts blow at p, 0 to 1: long bands that cross the water with the wind
func gust(p: Vector2) -> float:
	var along := p.dot(WIND) + 22.0 * sin(p.dot(WIND.orthogonal()) * 0.021 + 1.0)
	var phase := fposmod((along - GUST_SPEED * time) / GUST_EVERY, 1.0)
	return gusts * smoothstep(0.62, 0.72, phase) * smoothstep(0.94, 0.80, phase)
