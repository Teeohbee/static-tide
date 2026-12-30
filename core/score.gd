class_name Score
extends RefCounted
# The music, as rules and raw samples: a slow, wandering walk round a few dark D minor chords, held long
# under the rain. Long synth pads in the old film-noir way, but kept warm so it stays cosy. The electric-piano
# lead plays only Mei's motif.
# Nothing here touches a node: Ambience plays it, and tests read it.
# Every sound is synthesised here, so there is no licence to track beyond the project's own.

const MIX_RATE := 22050
const ROOT_HZ := 73.42  # D2. Chords are written in semitones above it

# The pad is rendered once as a seamless loop at PAD_HZ, then pitched to each chord note. The loop lasts
# PAD_LOOP seconds, and every partial is a whole number of cycles in that time, so it never clicks.
const PAD_HZ := 220.0
const PAD_LOOP := 8.0
const BASS_HZ := ROOT_HZ
const LEAD_HZ := 440.0
const LEAD_SECONDS := 5.0

# Each chord: the bass note, then four pad notes, as semitones above D2.
const CHORDS := {
	"Dm9": {"bass": 0, "pad": [7, 15, 22, 26]},
	"Bbmaj9": {"bass": -4, "pad": [12, 19, 22, 27]},
	"Gm9": {"bass": 5, "pad": [8, 15, 19, 24]},
	"Cadd9": {"bass": -2, "pad": [10, 17, 24, 26]},
	"Asus4": {"bass": 7, "pad": [12, 14, 19, 24]},
	"Am7": {"bass": -5, "pad": [10, 14, 17, 22]},
	"Fmaj7": {"bass": 3, "pad": [10, 14, 19, 26]},
	"Fmaj9": {"bass": 3, "pad": [7, 14, 17, 22]},
	"Cmaj7": {"bass": -2, "pad": [14, 17, 21, 26]},
	"Ebmaj7": {"bass": 1, "pad": [8, 12, 13, 17]},
	"Gm11": {"bass": 5, "pad": [8, 10, 15, 19]},
}

# Where each chord may drift next. Never to itself, so something always moves, however slowly.
const NEXT := {
	"Dm9": ["Bbmaj9", "Gm9", "Fmaj7", "Cadd9"],
	"Bbmaj9": ["Cadd9", "Gm9", "Dm9", "Fmaj7"],
	"Gm9": ["Asus4", "Bbmaj9", "Dm9"],
	"Cadd9": ["Dm9", "Am7", "Fmaj7"],
	"Asus4": ["Dm9", "Dm9", "Am7"],
	"Am7": ["Bbmaj9", "Fmaj7", "Dm9"],
	"Fmaj7": ["Gm9", "Bbmaj9", "Cadd9"],
}

const DAY_NEXT := {
	"Fmaj9": ["Bbmaj9", "Cmaj7", "Am7"],
	"Bbmaj9": ["Fmaj9", "Cmaj7", "Gm9"],
	"Cmaj7": ["Fmaj9", "Am7", "Bbmaj9"],
	"Am7": ["Bbmaj9", "Fmaj9", "Gm9"],
	"Gm9": ["Cmaj7", "Bbmaj9", "Fmaj9"],
}
const STORM_NEXT := {
	"Dm9": ["Ebmaj7", "Gm11", "Asus4"],
	"Ebmaj7": ["Dm9", "Asus4"],
	"Gm11": ["Ebmaj7", "Asus4", "Dm9"],
	"Asus4": ["Dm9", "Gm11"],
}
const HAUL_NEXT := {
	"Dm9": ["Bbmaj9", "Gm9"],
	"Bbmaj9": ["Asus4", "Dm9"],
	"Gm9": ["Asus4", "Dm9"],
	"Asus4": ["Dm9", "Bbmaj9"],
}
const FINALE_NEXT := {"Gm9": ["Bbmaj9"], "Bbmaj9": ["Fmaj7"], "Fmaj7": ["Asus4"], "Asus4": ["Dm9"], "Dm9": ["Gm9"]}
const ENDING_NEXT := {"Fmaj9": ["Cmaj7"], "Cmaj7": ["Dm9"], "Dm9": ["Bbmaj9"], "Bbmaj9": ["Fmaj9"]}

const FIRST_CHORD := "Dm9"
const CHORD_SECONDS := Vector2(16.0, 26.0)  # how long a chord holds
const CROSSFADE := 7.0  # seconds one chord takes to melt into the next
const STATE_FADE := 3.0
# Mei and the koi: semitones above D2 and the seconds before the next note. Up like a bell, then down to rest on
# the ninth, unresolved. A draft for Toby to change.
const MOTIF := [[31, 0.6], [36, 0.6], [34, 0.4], [31, 0.8], [29, 0.4], [31, 1.2], [27, 0.6], [26, 1.8]]
const HAUL_BPM := Vector2(84.0, 140.0)  # The pulse, slack line to breaking point

# Each state: its chord walk, the low-pass range and how fast it sweeps (Hz/s), how long chords hold, the pads'
# level against the mix, and whether leads fall, the bass pulses or a radio crackles
const STATE_NAMES: Array[String] = ["night", "day", "indoors", "haul", "storm", "finale", "ending"]
const NONE := ""  # The score rests
const STATES := {
	"night": {"next": NEXT, "first": "Dm9", "cutoff": Vector2(700, 2400), "sweep": 35.0,
		"chord_seconds": CHORD_SECONDS, "pad_db": 0.0, "lead": false},
	"day": {"next": DAY_NEXT, "first": "Fmaj9", "cutoff": Vector2(1800, 4200), "sweep": 50.0,
		"chord_seconds": Vector2(14.0, 22.0), "pad_db": -1.0, "lead": false},
	"indoors": {"next": NEXT, "first": "Dm9", "cutoff": Vector2(450, 800), "sweep": 20.0,
		"chord_seconds": CHORD_SECONDS, "pad_db": -3.0, "lead": false, "crackle": true},
	"haul": {"next": HAUL_NEXT, "first": "Dm9", "cutoff": Vector2(900, 1800), "sweep": 60.0,
		"chord_seconds": Vector2(6.0, 9.0), "pad_db": -60.0, "lead": false, "pulse": true},
	"storm": {"next": STORM_NEXT, "first": "Dm9", "cutoff": Vector2(400, 3200), "sweep": 180.0,
		"chord_seconds": Vector2(10.0, 16.0), "pad_db": 0.0, "lead": false},
	"finale": {"next": FINALE_NEXT, "first": "Gm9", "cutoff": Vector2(1000, 3000), "sweep": 40.0,
		"chord_seconds": Vector2(12.0, 16.0), "pad_db": 0.0, "lead": false},
	"ending": {"next": ENDING_NEXT, "first": "Fmaj9", "cutoff": Vector2(1400, 3600), "sweep": 30.0,
		"chord_seconds": Vector2(14.0, 20.0), "pad_db": 0.0, "lead": false},
}

# The story's moments outrank the haul, the haul the roof, the roof the storm, and the storm the light
static func state_for(hauling: bool, indoors: bool, storm: bool, daylight: float, story := "") -> String:
	if story in ["finale", "ending"]:
		return story
	if hauling:
		return "haul"
	if indoors:
		return "indoors"
	if storm:
		return "storm"
	return "day" if daylight > 0.5 else "night"

static func haul_pulse_seconds(line_load: float) -> float:
	return 60.0 / lerpf(HAUL_BPM.x, HAUL_BPM.y, clampf(line_load, 0.0, 1.0)) / 2.0
const LEAD_RANGE := Vector2i(24, 41)  # semitones above D2 a lead note may sit in (D4 to G5)
const LEAD_GAP := Vector2(7.0, 18.0)  # quiet between phrases
const LEAD_STEP := Vector2(0.9, 1.8)  # between the notes of a phrase

static func hz(semitones: float) -> float:
	return ROOT_HZ * pow(2.0, semitones / 12.0)

static func next_chord(current: String, rng: RandomNumberGenerator, state := "night") -> String:
	var walk: Dictionary = STATES[state].next
	var options: Array = walk.get(current, [STATES[state].first])
	return options[rng.randi() % options.size()]

static func chord_length(rng: RandomNumberGenerator, state := "night") -> float:
	var hold: Vector2 = STATES[state].chord_seconds
	return rng.randf_range(hold.x, hold.y)

# pitch_scale for each pad voice and the bass, against the rendered loops
static func pad_scales(chord: String) -> Array[float]:
	var out: Array[float] = []
	for semi: int in CHORDS[chord].pad:
		out.append(hz(semi) / PAD_HZ)
	return out

static func bass_scale(chord: String) -> float:
	return hz(CHORDS[chord].bass) / BASS_HZ

# The notes a lead phrase may use over a chord: its own tones lifted an octave or two, so it never clashes
static func lead_notes(chord: String) -> Array[int]:
	var out: Array[int] = []
	var tones: Array = CHORDS[chord].pad.duplicate()
	tones.append(CHORDS[chord].bass)
	for semi: int in tones:
		for lift: int in [12, 24, 36]:
			var n: int = semi + lift
			if n >= LEAD_RANGE.x and n <= LEAD_RANGE.y and not out.has(n):
				out.append(n)
	out.sort()
	return out

# One to three notes, stepping gently (mostly downwards, like rain off a ledge)
static func lead_phrase(chord: String, rng: RandomNumberGenerator) -> Array[int]:
	var notes := lead_notes(chord)
	var phrase: Array[int] = []
	var i := rng.randi_range(int(notes.size() / 2.0), notes.size() - 1)
	for n in rng.randi_range(1, 3):
		phrase.append(notes[i])
		i = clampi(i + (rng.randi_range(-2, 0) if rng.randf() < 0.75 else 1), 0, notes.size() - 1)
	return phrase

static func lead_scale(semitones: int) -> float:
	return hz(semitones) / LEAD_HZ

# --- Rendering. Each returns mono 16-bit samples at MIX_RATE ---

# A warm, slightly hollow saw: the first ten harmonics, rolled off, with the even ones softer
static func _pad_table(size: int) -> PackedFloat32Array:
	var table := PackedFloat32Array()
	table.resize(size + 1)
	for i in size + 1:
		var x := TAU * i / size
		var v := 0.0
		for h in range(1, 11):
			var amp := 1.0 / pow(h, 1.25) * (0.6 if h % 2 == 0 else 1.0)
			v += sin(x * h) * amp
		table[i] = v * 0.45
	return table

# Three detuned copies of the saw drifting against each other, each slowly swelling, for a wide pad.
# Frequencies are snapped to whole cycles per loop, so the end meets the start exactly.
static func render_pad() -> PackedByteArray:
	var size := 2048
	var table := _pad_table(size)
	var count := int(PAD_LOOP * MIX_RATE)
	var step := 1.0 / PAD_LOOP
	var oscs := [PAD_HZ, PAD_HZ + step * 2.0, PAD_HZ - step]  # 0.25 Hz and 0.125 Hz of slow chorus
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / MIX_RATE
		var v := 0.0
		for o in oscs.size():
			var p: float = fposmod(oscs[o] * t, 1.0) * size
			var k := int(p)
			var s := lerpf(table[k], table[k + 1], p - k)
			# each copy breathes in and out on its own, once or twice a loop
			var breath := 0.75 + 0.25 * sin(TAU * (o + 1) * t / PAD_LOOP + o * 2.1)
			v += s * breath
		data.encode_s16(i * 2, int(clampf(v * 0.33, -1.0, 1.0) * 32767))
	return data

# A round sub with a touch of second harmonic so it reads on small speakers, swelling once a loop
static func render_bass() -> PackedByteArray:
	var count := int(PAD_LOOP * MIX_RATE)
	var f := snappedf(BASS_HZ, 1.0 / PAD_LOOP)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / MIX_RATE
		var v := sin(TAU * f * t) * 0.8 + sin(TAU * f * 2.0 * t) * 0.18
		v *= 0.8 + 0.2 * sin(TAU * t / PAD_LOOP)
		data.encode_s16(i * 2, int(clampf(v * 0.7, -1.0, 1.0) * 32767))
	return data

# A soft electric-piano note: a sine bent by a fading 2:1 FM partner, so it starts glassy and melts
static func render_lead() -> PackedByteArray:
	var count := int(LEAD_SECONDS * MIX_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / MIX_RATE
		var attack := minf(t / 0.012, 1.0)
		var env := attack * exp(-t * 0.9)
		var bright := exp(-t * 3.5) * 1.6
		var mod := sin(TAU * LEAD_HZ * 2.0 * t) * bright
		var v := sin(TAU * LEAD_HZ * t + mod) * env
		v += sin(TAU * LEAD_HZ * 0.5 * t) * env * 0.15  # a little body underneath
		data.encode_s16(i * 2, int(clampf(v * 0.55, -1.0, 1.0) * 32767))
	return data

# A plucked bass note for the haul's pulse: a quick thump of the root that dies in a third of a second
static func render_pulse() -> PackedByteArray:
	var count := int(0.4 * MIX_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / MIX_RATE
		var v := (sin(TAU * BASS_HZ * t) * 0.8 + sin(TAU * BASS_HZ * 2.0 * t) * 0.3) * exp(-t * 9.0)
		v *= minf(1.0, t * 400.0) * minf(1.0, (count - 1 - i) / (0.02 * MIX_RATE))
		data.encode_s16(i * 2, int(clampf(v * 0.8, -1.0, 1.0) * 32767))
	return data

# Vinyl-ish crackle and a faint hiss under the indoor radio, a seamless PAD_LOOP long
static func render_crackle() -> PackedByteArray:
	var count := int(PAD_LOOP * MIX_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1984
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		samples[i] = rng.randf_range(-1.0, 1.0) * 0.02
	for pop in 90:
		var at := rng.randi_range(0, count - 1)
		var size := rng.randf_range(0.15, 0.6) * (1.0 if rng.randf() < 0.5 else -1.0)
		for k in 40:
			samples[(at + k) % count] += size * exp(-k * 0.25) * (1.0 if k % 2 == 0 else -0.6)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767))
	return data
