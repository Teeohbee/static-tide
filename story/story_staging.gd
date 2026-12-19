class_name StoryStaging
extends RefCounted
# How the story's big conversations are shot and scored. A line may carry "shot" (an establishing shot by name, or
# "speaker" to push in on whoever's talking) and "music" ("finale" or "ending" for their states, "hush" for
# silence, "score" for the ordinary score). Each carries on to the lines after it until another line changes it; the conversation's end
# lets both go.

const SHOTS := ["seawall", "shrine", "speaker"]
const MUSIC := ["finale", "ending", "hush", "score"]
const PUSH_SECONDS := 4.0  # A push-in is slow: the speaker grows over a few lines
const PUSH_DISTANCE := Vector2(5.5, 2.6)  # From this far off the speaker's face to this close
const HUSH_SECONDS := 1.5

# Per line: {shot, music}, with "" for none
static func resolve(lines: Array) -> Array:
	var staged := []
	var shot := ""
	var music := ""
	for line: Dictionary in lines:
		shot = String(line.get("shot", shot))
		music = String(line.get("music", music))
		staged.append({"shot": shot, "music": music})
	return staged

static func is_staged(lines: Array) -> bool:
	return lines.any(func(line: Dictionary) -> bool: return line.has("shot") or line.has("music"))

# Across the canal at the floodgate and the seawall's lit sign, from low on the water
static func seawall_shot() -> Transform3D:
	var eye := Vector3(52.0, 2.6, 5.0)
	return Transform3D(Basis.looking_at(Vector3(WardBuilder.SEAWALL_X, 6.5, -1.0) - eye), eye)

# The old shrine's gate from the canal, low, with the water in front where the koi circle
static func shrine_shot() -> Transform3D:
	var eye := Vector3(1.5, 5.0, 5.5)
	return Transform3D(Basis.looking_at(Vector3(-4.0, -0.4, -6.0) - eye), eye)

# On the speaker's face from in front, t from 0 (wide) to 1 (close)
static func push_shot(face: Vector3, facing: float, t: float) -> Transform3D:
	var s := smoothstep(0.0, 1.0, clampf(t, 0.0, 1.0))
	var toward := Vector3(-sin(facing), 0, -cos(facing))
	var side := Vector3(toward.z, 0, -toward.x) * 0.6
	var eye := face + (toward + side).normalized() * lerpf(PUSH_DISTANCE.x, PUSH_DISTANCE.y, s) + Vector3(0, 0.1, 0)
	var aim := face - Vector3(0, 0.45, 0)  # Below the face, so it sits in the upper half, clear of the dialogue box
	return Transform3D(Basis.looking_at(aim - eye), eye)
