class_name SoundEmitters
# The ward's places heard where they are, a short-reach 3D loop each on the Ambient bus

const GROUP := &"sound_emitters"
const STORM_BUZZ_DB := 6.0

const SPECS := {
	"neon": {"db": -14.0, "reach": 11.0, "when": ""},
	"sizzle": {"db": -10.0, "reach": 12.0, "when": ""},
	"arcade": {"db": -12.0, "reach": 22.0, "when": ""},
	"roar": {"db": -6.0, "reach": 26.0, "when": ""},
	"gulls": {"db": -10.0, "reach": 45.0, "when": "day"},
	"city": {"db": -6.0, "reach": 420.0, "when": "night"},
}

static var _streams := {}

static func make(kind: String, at: Vector3) -> AudioStreamPlayer3D:
	var spec: Dictionary = SPECS[kind]
	if not _streams.has(kind):
		_streams[kind] = SoundKit.place_loop(kind)
	var e := AudioStreamPlayer3D.new()
	e.name = kind.capitalize() + "Sound"
	e.stream = _streams[kind]
	e.bus = Audio.AMBIENT_BUS
	e.volume_db = spec.db
	e.max_distance = spec.reach
	e.unit_size = spec.reach * 0.25
	e.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	e.position = at
	e.autoplay = spec.when == ""
	e.set_meta("kind", kind)
	e.add_to_group(GROUP)
	return e

static func follow_daylight(tree: SceneTree, daylight: float) -> void:
	for e: AudioStreamPlayer3D in tree.get_nodes_in_group(GROUP):
		var when: String = SPECS[e.get_meta("kind")].when
		if when == "":
			continue
		var wanted := daylight > 0.5 if when == "day" else daylight < 0.5
		if wanted != e.playing:
			if wanted:
				e.play()
			else:
				e.stop()

# Call when indoors or the storm changes, never per frame
static func mix(tree: SceneTree, indoors: bool, storm: bool) -> void:
	for e: AudioStreamPlayer3D in tree.get_nodes_in_group(GROUP):
		var kind: String = e.get_meta("kind")
		var db: float = SPECS[kind].db
		if storm and kind == "neon":
			db += STORM_BUZZ_DB
		if indoors:
			db -= Audio.INDOORS_DUCK_DB
		e.volume_db = db
