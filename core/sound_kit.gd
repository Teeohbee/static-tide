class_name SoundKit
extends RefCounted
# Every sound effect, made in code (the music has its own maker, Score). Each function renders one sound into a
# 16-bit AudioStreamWAV. One-shots (chimes, footsteps) end in silence; loops (engine, water lap, winch) are built
# to loop forever without a click at the seam. The Audio autoload renders these once and plays them.

const MIX_RATE := 22050.0
const CHIME_TAIL_SECONDS := 0.25  # The last note of a chime rings on this long
# A noisy loop is rendered this much longer than it plays, and the extra is faded over its start, so the end runs
# straight back into the beginning
const LOOP_CROSSFADE_SECONDS := 0.05

const FOOTSTEP_SECONDS := 0.22

const ENGINE_LOOP_SECONDS := 1.0
const ENGINE_FIRING_HZ := 18.0  # Pops a second at idle pitch; a whole number fit in the loop

const WATER_LAP_LOOP_SECONDS := 4.0
const WATER_LAP_PLIPS := 5  # Little drops and bubbles against the hull in each loop

const WINCH_LOOP_SECONDS := 0.5
const WINCH_CLICKS_PER_LOOP := 15  # The ratchet's teeth going past

# A short chime of notes, in Hz, each lasting note_length seconds: the game's first sound, from the old Ambience
static func chime(notes: Array, note_length: float, volume: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var frames_per_note := int(note_length * MIX_RATE)
	var tail_frames := int(CHIME_TAIL_SECONDS * MIX_RATE)
	for note_index in notes.size():
		var note_hz: float = notes[note_index]
		var is_last_note := note_index == notes.size() - 1
		var note_frames := frames_per_note + (tail_frames if is_last_note else 0)
		for frame in note_frames:
			var seconds := frame / MIX_RATE
			var envelope := exp(-seconds * 7.0)
			var tone := sin(TAU * note_hz * seconds) * 0.7 + sin(TAU * note_hz * 2.0 * seconds) * 0.2
			samples.append(tone * envelope * volume)
	return _to_wav(samples, false)

# One footfall on a wet quay: a soft heel thud, the scuff of a sole, and a small splash (left out on a dry floor).
# The seed picks the variation, so a walk doesn't repeat the same step.
static func footstep(variation_seed: int, wet := true) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = variation_seed
	var thud_start_hz := rng.randf_range(95.0, 125.0)
	var scuff_amount := rng.randf_range(0.25, 0.4)
	var splash_amount := rng.randf_range(0.08, 0.18) if wet else 0.0
	var frame_count := int(FOOTSTEP_SECONDS * MIX_RATE)
	var samples := PackedFloat32Array()
	var thud_phase := 0.0
	var slow_noise := 0.0
	var fast_noise := 0.0
	for frame in frame_count:
		var seconds := frame / MIX_RATE
		var white := rng.randf() * 2.0 - 1.0
		fast_noise += (white - fast_noise) * 0.35
		slow_noise += (white - slow_noise) * 0.05
		# The thud drops in pitch as the heel lands
		var thud_hz := lerpf(thud_start_hz, thud_start_hz * 0.5, minf(seconds / 0.06, 1.0))
		thud_phase += thud_hz / MIX_RATE
		var thud := sin(thud_phase * TAU) * exp(-seconds * 40.0) * 0.7
		var scuff := (fast_noise - slow_noise) * exp(-seconds * 25.0) * scuff_amount
		var splash_seconds := maxf(seconds - 0.012, 0.0)
		var splash_sample := (white - fast_noise) * exp(-splash_seconds * 30.0) * splash_amount
		# Fade the very end to nothing so the step never stops on a click
		var fade_to_end := 1.0 - float(frame) / (frame_count - 1)
		samples.append((thud + scuff + splash_sample) * fade_to_end)
	return _to_wav(samples, false)

const CLANK_SECONDS := 0.45
const CLANK_RING_HZ := 900.0  # Where the cable and the winch drum ring
const SNAP_SECONDS := 0.5

# A surge hitting the haul line: a burst of noise rung through a narrow band at 900 Hz, with a higher partial
# for the metal, dying away fast
static func clank() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900
	var frame_count := int(CLANK_SECONDS * MIX_RATE)
	var samples := PackedFloat32Array()
	var ring_low := _Resonator.new(CLANK_RING_HZ, 0.996)
	var ring_high := _Resonator.new(CLANK_RING_HZ * 2.76, 0.993)
	for frame in frame_count:
		var seconds := frame / MIX_RATE
		var strike := (rng.randf() * 2.0 - 1.0) * exp(-seconds * 160.0)
		var rung := ring_low.step(strike) * 0.05 + ring_high.step(strike) * 0.025
		var fade_to_end := 1.0 - float(frame) / (frame_count - 1)
		samples.append(clampf((strike * 0.35 + rung) * exp(-seconds * 9.0) * fade_to_end, -1.0, 1.0))
	return _to_wav(samples, false)

# The line parting: a sharp click of white noise, then the loose end whipping away as a pluck that falls from
# high to low
static func snap() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var frame_count := int(SNAP_SECONDS * MIX_RATE)
	var samples := PackedFloat32Array()
	var pluck_phase := 0.0
	for frame in frame_count:
		var seconds := frame / MIX_RATE
		var click := (rng.randf() * 2.0 - 1.0) * exp(-seconds * 260.0) * 0.9
		var pluck_hz := lerpf(1100.0, 160.0, minf(seconds / 0.3, 1.0))
		pluck_phase += pluck_hz / MIX_RATE
		var pluck_sample := (sin(pluck_phase * TAU) * 0.8 + sin(pluck_phase * TAU * 2.0) * 0.2) * exp(-seconds * 8.0) * 0.45
		var fade_to_end := 1.0 - float(frame) / (frame_count - 1)
		samples.append(clampf((click + pluck_sample) * fade_to_end, -1.0, 1.0))
	return _to_wav(samples, false)

const SWISH_SECONDS := 0.32

# A rod whipped through the air: noise through a resonant band-pass that sweeps from 700 Hz up to 3 kHz, quick
# to swell and quicker to die
static func swish() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 330
	var frame_count := int(SWISH_SECONDS * MIX_RATE)
	var samples := PackedFloat32Array()
	var low := 0.0
	var band := 0.0
	for frame in frame_count:
		var seconds := frame / MIX_RATE
		var t := seconds / SWISH_SECONDS
		var centre := lerpf(700.0, 3000.0, t * t)
		var f := 2.0 * sin(PI * centre / MIX_RATE)
		var damping := 0.35  # A narrow band: a whistle more than a hiss
		var noise := rng.randf() * 2.0 - 1.0
		var high := noise - low - damping * band
		band += f * high
		low += f * band
		var envelope := smoothstep(0.0, 0.35, t) * pow(1.0 - t, 2.0)
		samples.append(clampf(band * envelope * 0.9, -1.0, 1.0))
	return _to_wav(samples, false)

const THUNK_SECONDS := 0.22
const GRIND_LOOP_SECONDS := 0.4  # Twenty 20 Hz judders, so the loop seam falls between two
const CREAK_LOOP_SECONDS := 1.6  # Two groans of the cable a loop
const SPLASH_SECONDS_SMALL := 0.3
const SPLASH_SECONDS_BIG := 0.6
const PLOP_SECONDS := 0.25
const FLOP_SECONDS := 0.32

# Water thrown up and falling back: noise with a 3 ms attack, darker and longer the bigger it is (size 0 is a
# bite at the float, 1 a fish coming out of the water), with a low gulp under the big ones
static func splash(size: float) -> AudioStreamWAV:
	size = clampf(size, 0.0, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + int(size * 100.0)
	var frame_count := int(lerpf(SPLASH_SECONDS_SMALL, SPLASH_SECONDS_BIG, size) * MIX_RATE)
	var smoothing := lerpf(0.5, 0.18, size)  # How much of each new noise sample gets through: less is darker
	var decay := lerpf(16.0, 8.0, size)
	var samples := PackedFloat32Array()
	var water := 0.0
	var gulp_phase := 0.0
	for frame in frame_count:
		var seconds := frame / MIX_RATE
		water += ((rng.randf() * 2.0 - 1.0) - water) * smoothing
		var envelope := minf(seconds / 0.003, 1.0) * exp(-seconds * decay)
		gulp_phase += lerpf(220.0, 90.0, minf(seconds / 0.12, 1.0)) / MIX_RATE
		var gulp := sin(gulp_phase * TAU) * exp(-seconds * 22.0) * 0.35 * size
		var fade_to_end := 1.0 - float(frame) / (frame_count - 1)
		samples.append(clampf((water * 0.9 * envelope + gulp) * fade_to_end, -1.0, 1.0))
	return _to_wav(samples, false)

# The float landing: a tick of noise as it hits, and a drop of pitch from 600 to 180 Hz as it goes under
static func plop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 600
	var frame_count := int(PLOP_SECONDS * MIX_RATE)
	var samples := PackedFloat32Array()
	var phase := 0.0
	for frame in frame_count:
		var seconds := frame / MIX_RATE
		var tick := (rng.randf() * 2.0 - 1.0) * exp(-seconds * 600.0) * 0.4
		phase += lerpf(600.0, 180.0, minf(seconds / 0.08, 1.0)) / MIX_RATE
		var drop := sin(phase * TAU) * minf(seconds / 0.002, 1.0) * exp(-seconds * 24.0) * 0.6
		var fade_to_end := 1.0 - float(frame) / (frame_count - 1)
		samples.append(clampf((tick + drop) * fade_to_end, -1.0, 1.0))
	return _to_wav(samples, false)

# The hook setting: a hard knock with no attack (a tick of noise) and a low body that drops from 140 to 60 Hz,
# like a fist on a boat's side
static func thunk() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var frame_count := int(THUNK_SECONDS * MIX_RATE)
	var samples := PackedFloat32Array()
	var phase := 0.0
	for frame in frame_count:
		var seconds := frame / MIX_RATE
		var knock := (rng.randf() * 2.0 - 1.0) * exp(-seconds * 400.0) * 0.3
		phase += lerpf(140.0, 60.0, minf(seconds / 0.06, 1.0)) / MIX_RATE
		var body := sin(phase * TAU) * exp(-seconds * 18.0) * 0.6
		var fade_to_end := 1.0 - float(frame) / (frame_count - 1)
		samples.append(clampf((knock + body) * fade_to_end, -1.0, 1.0))
	return _to_wav(samples, false)

# Gears under too much load: dark noise judders at 20 Hz over a strained 90 Hz hum. Played under the winch as
# the line nears breaking.
static func grind_loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var loop_frames := int(GRIND_LOOP_SECONDS * MIX_RATE)
	var frame_count := loop_frames + int(LOOP_CROSSFADE_SECONDS * MIX_RATE)
	var samples := PackedFloat32Array()
	var dark := 0.0
	for frame in frame_count:
		var seconds := frame / MIX_RATE
		dark += ((rng.randf() * 2.0 - 1.0) - dark) * 0.12
		var judder := 0.45 + 0.55 * pow(0.5 + 0.5 * sin(TAU * 20.0 * seconds), 3.0)
		var hum := sin(TAU * 90.0 * seconds) * 0.25 + sin(TAU * 135.0 * seconds) * 0.1
		samples.append((dark * 0.9 + hum) * judder * 0.7)
	return _to_wav(_fold_into_loop(samples, loop_frames), true)

# A heavy cable under load: two slow groans a loop, a rough 60 Hz buzz with its harmonics, swelling and bending
# up as the strain takes it, over the hiss of steel on the sheave
static func creak_loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 64
	var loop_frames := int(CREAK_LOOP_SECONDS * MIX_RATE)
	var frame_count := loop_frames + int(LOOP_CROSSFADE_SECONDS * MIX_RATE)
	var samples := PackedFloat32Array()
	var phase := 0.0
	var hiss := 0.0
	for frame in frame_count:
		var seconds := frame / MIX_RATE
		var lap := fmod(seconds / CREAK_LOOP_SECONDS * 2.0, 1.0)  # Through each groan, 0 to 1
		var groan := pow(sin(lap * PI), 4.0)
		phase += (58.0 + 14.0 * groan) / MIX_RATE
		var buzz := 0.0
		for harmonic: float in [1.0, 2.0, 3.0, 5.0]:
			buzz += sin(phase * TAU * harmonic) / harmonic
		hiss += ((rng.randf() * 2.0 - 1.0) - hiss) * 0.3
		samples.append((buzz * 0.45 * groan + hiss * 0.08 * (0.3 + groan)) * 0.8)
	return _to_wav(_fold_into_loop(samples, loop_frames), true)

# A fish landed on deck: two quick, low, wet thumps
static func flop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 140
	var frame_count := int(FLOP_SECONDS * MIX_RATE)
	var samples := PackedFloat32Array()
	var smack := 0.0
	for frame in frame_count:
		var seconds := frame / MIX_RATE
		smack += ((rng.randf() * 2.0 - 1.0) - smack) * 0.3
		var sound := 0.0
		for beat: Array in [[0.0, 1.0], [0.11, 0.7]]:
			var since: float = seconds - beat[0]
			if since >= 0.0:
				var thump_hz := lerpf(150.0, 70.0, minf(since / 0.05, 1.0))
				sound += (sin(TAU * thump_hz * since) * 0.7 + smack * 0.3) * exp(-since * 40.0) * beat[1]
		var fade_to_end := 1.0 - float(frame) / (frame_count - 1)
		samples.append(clampf(sound * fade_to_end, -1.0, 1.0))
	return _to_wav(samples, false)

# A two-pole band-pass: rings at its frequency when struck; decay near 1 rings longer
class _Resonator:
	var a1: float
	var a2: float
	var y1 := 0.0
	var y2 := 0.0
	func _init(hz: float, decay: float) -> void:
		a1 = 2.0 * decay * cos(TAU * hz / MIX_RATE)
		a2 = -decay * decay
	func step(x: float) -> float:
		var y := x + a1 * y1 + a2 * y2
		y2 = y1
		y1 = y
		return y

# The outboard ticking over: a train of low pops (a thump and a burst of dark noise) over a steady hum. Played
# faster and louder as the barge picks up speed.
static func engine_loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 18
	var loop_frames := int(ENGINE_LOOP_SECONDS * MIX_RATE)
	var frame_count := loop_frames + int(LOOP_CROSSFADE_SECONDS * MIX_RATE)
	var frames_per_pop := int(MIX_RATE / ENGINE_FIRING_HZ)
	var pop_seconds := frames_per_pop / MIX_RATE
	var samples := PackedFloat32Array()
	var dark_noise := 0.0
	var pop_loudness := 1.0
	for frame in frame_count:
		var frame_in_pop := frame % frames_per_pop
		if frame_in_pop == 0:
			pop_loudness = rng.randf_range(0.7, 1.0)  # No two pops quite alike, so it doesn't buzz
			dark_noise = 0.0
		var seconds_in_pop := frame_in_pop / MIX_RATE
		var white := rng.randf() * 2.0 - 1.0
		dark_noise += (white - dark_noise) * 0.15
		var pop_envelope := exp(-seconds_in_pop * 45.0) * (1.0 - seconds_in_pop / pop_seconds)
		var pop := (sin(TAU * 70.0 * seconds_in_pop) * 0.6 + dark_noise * 0.5) * pop_envelope * pop_loudness
		var seconds := frame / MIX_RATE
		var hum := sin(TAU * 36.0 * seconds) * 0.15 + sin(TAU * 54.0 * seconds) * 0.08
		samples.append((pop + hum) * 0.6)
	return _to_wav(_fold_into_loop(samples, loop_frames), true)

# Canal water slapping the hull: dark, rolling noise that swells and falls in uneven laps, with the odd plip
static func water_lap_loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var loop_frames := int(WATER_LAP_LOOP_SECONDS * MIX_RATE)
	var frame_count := loop_frames + int(LOOP_CROSSFADE_SECONDS * MIX_RATE)
	var plip_starts: Array[int] = []
	for plip in WATER_LAP_PLIPS:
		plip_starts.append(rng.randi_range(0, loop_frames - 1))
	var samples := PackedFloat32Array()
	var brown := 0.0
	var rolling := 0.0
	for frame in frame_count:
		var seconds := frame / MIX_RATE
		var white := rng.randf() * 2.0 - 1.0
		brown = clampf(brown + white * 0.03, -1.0, 1.0) * 0.995
		rolling += (brown - rolling) * 0.08
		# Two slow swells a whole number of times round the loop, so the laps line up at the seam
		var big_lap := 0.5 + 0.5 * sin(TAU * 3.0 * seconds / WATER_LAP_LOOP_SECONDS)
		var small_lap := 0.5 + 0.5 * sin(TAU * 5.0 * seconds / WATER_LAP_LOOP_SECONDS + 1.3)
		var swell := 0.35 + 0.65 * big_lap * big_lap * (0.6 + 0.4 * small_lap)
		samples.append(rolling * swell * 2.2)
	# Each plip is a tiny rising chirp laid over the water
	var plip_frames := int(0.08 * MIX_RATE)
	for plip_start in plip_starts:
		for frame_in_plip in plip_frames:
			var plip_seconds := frame_in_plip / MIX_RATE
			var plip_hz := lerpf(600.0, 1400.0, float(frame_in_plip) / plip_frames)
			samples[plip_start + frame_in_plip] += sin(TAU * plip_hz * plip_seconds) * exp(-plip_seconds * 60.0) * 0.12
	return _to_wav(_fold_into_loop(samples, loop_frames), true)

# The reel's winch hauling line: ratchet clicks over a thin gear whine and a low rumble. Pitched up as the reel
# turns faster and the line strains.
static func winch_loop() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var loop_frames := int(WINCH_LOOP_SECONDS * MIX_RATE)
	var frame_count := loop_frames + int(LOOP_CROSSFADE_SECONDS * MIX_RATE)
	var frames_per_click := int(loop_frames / float(WINCH_CLICKS_PER_LOOP))
	var samples := PackedFloat32Array()
	var rumble := 0.0
	for frame in frame_count:
		var seconds := frame / MIX_RATE
		var seconds_in_click := (frame % frames_per_click) / MIX_RATE
		var white := rng.randf() * 2.0 - 1.0
		rumble += (white - rumble) * 0.04
		var click := white * exp(-seconds_in_click * 900.0) * 0.6
		click += sin(TAU * 2400.0 * seconds_in_click) * exp(-seconds_in_click * 300.0) * 0.25
		var whine := sin(TAU * 440.0 * seconds) * 0.06 + sin(TAU * 660.0 * seconds) * 0.03
		samples.append(click + whine + rumble * 0.4)
	return _to_wav(_fold_into_loop(samples, loop_frames), true)

# Folds the extra rendered past loop_frames back over the start, fading one into the other. The loop's first
# sample is then the one that followed its last, so playing round the seam sounds like playing straight on.
# --- The palette: noise, plucked string, thump and struck metal, and the shop's sounds built from them ---

const METAL_HARMONIC := [1.0, 2.0, 3.0, 4.2]
const METAL_INHARMONIC := [1.0, 2.76, 5.4, 8.93]  # A struck bar's partials

# Noise through a band-pass at filter_hz, swelling over attack seconds and dying over decay
static func noise_burst(filter_hz: float, attack: float, decay: float, noise_seed := 1) -> AudioStreamWAV:
	return _to_wav(_fade_out(_noise_burst(filter_hz, attack, decay, noise_seed)), false)

# A plucked string (Karplus-Strong): a burst of noise round a delay line the length of one period, softened each pass
static func pluck(freq: float, decay: float) -> AudioStreamWAV:
	return _to_wav(_fade_out(_pluck(freq, decay)), false)

# A soft heavy knock: a sine falling to freq with a tick on the front
static func thump(freq: float, decay: float) -> AudioStreamWAV:
	return _to_wav(_fade_out(_thump(freq, decay)), false)

# A struck piece of metal; inharmonic 0 rings like a bell in tune, 1 like a bar or a coin
static func metal(freq: float, inharmonic: float) -> AudioStreamWAV:
	return _to_wav(_fade_out(_metal(freq, inharmonic, 0.5)), false)

# Two detuned pings, the second a moment behind
static func coin() -> AudioStreamWAV:
	return _to_wav(_fade_out(_coin()), false)

# The till: the drawer's clunk and then the coin
static func register() -> AudioStreamWAV:
	var samples := _thump(85.0, 0.18)
	_mix(samples, _noise_burst(700.0, 0.002, 0.06, 41), 0, 0.5)
	_mix(samples, _coin(), int(0.11 * MIX_RATE), 1.0)
	return _to_wav(_fade_out(samples), false)

# A present handed over: paper rustling under a soft rising fifth
static func gift() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	samples.resize(int(0.6 * MIX_RATE))
	for burst in 3:
		_mix(samples, _noise_burst(3800.0, 0.01, 0.07, 50 + burst), int(burst * 0.05 * MIX_RATE), 0.35)
	_mix(samples, _soft_note(784.0, 0.4), int(0.08 * MIX_RATE), 0.4)
	_mix(samples, _soft_note(1175.0, 0.45), int(0.2 * MIX_RATE), 0.35)
	return _to_wav(_fade_out(samples), false)

# The shop door: the latch's click and the door's weight swinging to
static func door() -> AudioStreamWAV:
	var samples := _thump(110.0, 0.3)
	_mix(samples, _metal(2600.0, 1.0, 0.08), 0, 0.35)
	_mix(samples, _noise_burst(500.0, 0.03, 0.2, 61), 0, 0.3)
	return _to_wav(_fade_out(samples), false)

# The hull meeting a quay: a deep knock with a scrape of grit behind it
static func hull_bump() -> AudioStreamWAV:
	var samples := _thump(55.0, 0.4)
	_mix(samples, _noise_burst(350.0, 0.01, 0.3, 71), 0, 0.45)
	return _to_wav(_fade_out(samples), false)

static func _noise_burst(filter_hz: float, attack: float, decay: float, noise_seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = noise_seed
	var samples := PackedFloat32Array()
	var f := 2.0 * sin(PI * minf(filter_hz, MIX_RATE / 6.0) / MIX_RATE)
	var low := 0.0
	var band := 0.0
	for frame in int((attack + decay) * MIX_RATE):
		var seconds := frame / MIX_RATE
		var high := (rng.randf() * 2.0 - 1.0) - low - 0.5 * band
		band += f * high
		low += f * band
		var envelope := smoothstep(0.0, attack, seconds) if seconds < attack else exp(-(seconds - attack) * 5.0 / decay)
		samples.append(band * envelope * 0.8)
	return samples

static func _pluck(freq: float, decay: float) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq)
	var period := maxi(2, int(MIX_RATE / freq))
	var line := PackedFloat32Array()
	for i in period:
		line.append(rng.randf() * 2.0 - 1.0)
	var frame_count := int(decay * MIX_RATE)
	# Each pass round the line loses enough to fall about 40 dB by the end
	var loss := minf(1.0, pow(0.01, 1.0 / (decay * freq)) / cos(PI * freq / MIX_RATE))
	var samples := PackedFloat32Array()
	for frame in frame_count:
		var i := frame % period
		var next := line[(i + 1) % period]
		samples.append(line[i] * 0.6)
		line[i] = (line[i] + next) * 0.5 * loss
	return samples

static func _thump(freq: float, decay: float) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq) + 3
	var samples := PackedFloat32Array()
	var phase := 0.0
	for frame in int(decay * MIX_RATE):
		var seconds := frame / MIX_RATE
		phase += lerpf(freq * 1.6, freq, minf(seconds / 0.05, 1.0)) / MIX_RATE
		var body := sin(phase * TAU) * minf(seconds / 0.001, 1.0) * exp(-seconds * 4.5 / decay) * 0.7
		var tick := (rng.randf() * 2.0 - 1.0) * exp(-seconds * 500.0) * 0.25
		samples.append(body + tick)
	return samples

static func _metal(freq: float, inharmonic: float, seconds_long: float) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	for frame in int(seconds_long * MIX_RATE):
		var seconds := frame / MIX_RATE
		var ring := 0.0
		for partial in METAL_HARMONIC.size():
			var ratio := lerpf(METAL_HARMONIC[partial], METAL_INHARMONIC[partial], inharmonic)
			var hz := freq * ratio
			if hz > MIX_RATE * 0.45:
				continue
			ring += sin(TAU * hz * seconds) * exp(-seconds * (6.0 + 5.0 * partial) / seconds_long) / (partial + 1.5)
		samples.append(ring * minf(seconds / 0.0005, 1.0) * 0.7)
	return samples

static func _coin() -> PackedFloat32Array:
	var samples := _metal(2350.0, 0.8, 0.35)
	_mix(samples, _metal(2410.0, 0.8, 0.3), int(0.045 * MIX_RATE), 0.8)
	return samples

static func _soft_note(freq: float, seconds_long: float) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	for frame in int(seconds_long * MIX_RATE):
		var seconds := frame / MIX_RATE
		samples.append(sin(TAU * freq * seconds) * smoothstep(0.0, 0.015, seconds) * exp(-seconds * 6.0))
	return samples

# Adds more into samples from at_frame, growing samples if more runs past its end
static func _mix(samples: PackedFloat32Array, more: PackedFloat32Array, at_frame: int, gain: float) -> void:
	if samples.size() < at_frame + more.size():
		samples.resize(at_frame + more.size())
	for i in more.size():
		samples[at_frame + i] += more[i] * gain

# Keeps the peak clear of clipping and fades the last 20 ms so the end never clicks
static func _fade_out(samples: PackedFloat32Array) -> PackedFloat32Array:
	var peak := 0.0
	for sample in samples:
		peak = maxf(peak, absf(sample))
	var gain := 0.9 / peak if peak > 0.9 else 1.0
	var fade_frames := mini(int(0.02 * MIX_RATE), samples.size())
	for i in samples.size():
		var from_end := samples.size() - 1 - i
		samples[i] *= gain * (float(from_end) / fade_frames if from_end < fade_frames else 1.0)
	return samples

const BUZZ_SECONDS := 1.6

# Neon catching: a 100 Hz transformer buzz that stutters on, holds and fades, with a tick at each catch
static func buzz_up() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1800
	var samples := PackedFloat32Array()
	for frame in int(BUZZ_SECONDS * MIX_RATE):
		var seconds := frame / MIX_RATE
		var buzz := 0.0
		for harmonic in range(1, 7):
			buzz += sin(TAU * 100.0 * harmonic * seconds) / harmonic
		var stutter := 1.0 if seconds > 0.35 or fmod(seconds * 9.0, 1.0) > 0.4 else 0.1
		var swell := smoothstep(0.0, 0.5, seconds) * (1.0 - smoothstep(0.9, BUZZ_SECONDS, seconds))
		var tick := (rng.randf() * 2.0 - 1.0) * (0.5 if seconds < 0.35 and fmod(seconds * 9.0, 1.0) < 0.02 else 0.0)
		samples.append(buzz * 0.3 * stutter * swell + tick)
	return _to_wav(_fade_out(samples), false)

const SIGN_SECONDS := 2.2
const SIGN_OFF: Array[Vector2] = [Vector2(0.12, 0.22), Vector2(0.34, 0.4)]  # As HomeSignsMode.OFF

# A mended sign catching: ticks and buzz in time with its stutter, then a soft two-note glow as it holds
static func sign_lights() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1974
	var samples := PackedFloat32Array()
	for frame in int(SIGN_SECONDS * MIX_RATE):
		var seconds := frame / MIX_RATE
		var is_out := SIGN_OFF.any(func(out: Vector2) -> bool: return seconds >= out.x and seconds < out.y)
		var since := seconds
		for out in SIGN_OFF:
			if seconds >= out.y:
				since = seconds - out.y
		var buzz := 0.0
		for harmonic in range(1, 7):
			buzz += sin(TAU * 100.0 * harmonic * seconds) / harmonic
		buzz *= 0.0 if is_out else 0.22 * (1.0 - smoothstep(0.5, 1.6, seconds) * 0.8)
		var tick := 0.0 if is_out else (rng.randf() * 2.0 - 1.0) * 0.5 * exp(-since * 220.0)
		var held := maxf(seconds - SIGN_OFF[-1].y, 0.0)
		var glow := (sin(TAU * 392.0 * seconds) + 0.7 * sin(TAU * 587.33 * seconds)) * smoothstep(0.0, 0.12, held) * exp(-held * 2.2) * 0.22
		samples.append(buzz + tick + glow)
	return _to_wav(_fade_out(samples), false)

const DRONE_SECONDS := 1.6

# A parcel set down: a soft knock and two bright notes, under rotors that climb away
static func drone_drops() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	var turned := 0.0
	for frame in int(DRONE_SECONDS * MIX_RATE):
		var seconds := frame / MIX_RATE
		turned += (150.0 + 70.0 * seconds) / MIX_RATE
		var rotors := (sin(TAU * turned) + 0.5 * sin(TAU * turned * 2.02) + 0.3 * sin(TAU * turned * 3.01)) * 0.16 * exp(-seconds * 2.4)
		var knock := sin(TAU * 95.0 * seconds) * exp(-seconds * 26.0) * 0.7
		var notes := sin(TAU * 659.25 * seconds) * exp(-seconds * 6.0) * 0.16
		if seconds > 0.12:
			notes += sin(TAU * 987.77 * seconds) * exp(-(seconds - 0.12) * 4.5) * 0.16
		samples.append(rotors + knock + notes)
	return _to_wav(_fade_out(samples), false)

# --- Weather: four rain loops (wide, at full rate so the hiss keeps its top), the city hum and thunder ---

const RAIN_MIX_RATE := 44100.0
const RAIN_LOOP_SECONDS := 3.0
const CANAL_LOOP_SECONDS := 9.0  # Its drops are far enough apart to hear a short loop come round
const RAIN_PEAK := 0.8
const CANAL_PEAK := 0.45
const CANAL_DROPS_PER_SECOND := 28.0
const RAIN_KINDS := ["light", "heavy", "water", "roof"]
const HUM_HZ := 110.0
const HUM_LOOP_SECONDS := 1.0  # A whole number of cycles, so the seam is clean
const THUNDER_SECONDS := 4.5

# One of RAIN_KINDS, as a stereo loop; each side is rendered from its own noise, so the rain sits all round
static func rain_loop(kind: String) -> AudioStreamWAV:
	var on_canal := kind == "water"
	var loop_frames := int((CANAL_LOOP_SECONDS if on_canal else RAIN_LOOP_SECONDS) * RAIN_MIX_RATE)
	var frames := loop_frames + int(LOOP_CROSSFADE_SECONDS * RAIN_MIX_RATE)
	var sides := []
	for side in 2:
		var side_seed := 100 * RAIN_KINDS.find(kind) + side
		var samples := _canal_side(frames, side_seed) if on_canal else _rain_side(kind, frames, side_seed)
		sides.append(_fold_into_loop(samples, loop_frames))
	var peak := 0.0
	for side: PackedFloat32Array in sides:
		for sample in side:
			peak = maxf(peak, absf(sample))
	var gain := (CANAL_PEAK if on_canal else RAIN_PEAK) / peak
	var data := PackedByteArray()
	data.resize(loop_frames * 4)
	for frame in loop_frames:
		data.encode_s16(frame * 4, int(clampf(sides[0][frame] * gain, -1.0, 1.0) * 32767.0))
		data.encode_s16(frame * 4 + 2, int(clampf(sides[1][frame] * gain, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = int(RAIN_MIX_RATE)
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = loop_frames
	return wav

static func _rain_side(kind: String, frames: int, side_seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = side_seed
	var samples := PackedFloat32Array()
	samples.resize(frames)
	var low := 0.0  # One-pole low-pass of the noise
	var pink := 0.0
	var brown := 0.0
	var drop := 0.0  # A drop's tick, dying fast
	var drop_low := 0.0
	var drip_env := 0.0
	var drip_phase := 0.0
	var drip_hz := 0.0
	# Drops a second, how loud the bed of hiss is under them
	var drops_per_second: float = {"light": 260.0, "heavy": 1400.0, "roof": 700.0}[kind]
	for frame in frames:
		var white := rng.randf() * 2.0 - 1.0
		low += (white - low) * 0.25
		pink = pink * 0.86 + white * 0.14
		brown = clampf(brown + white * 0.02, -1.0, 1.0) * 0.998
		if rng.randf() < drops_per_second / RAIN_MIX_RATE:
			drop = rng.randf_range(0.2, 1.0)
		drop *= 0.9
		var tick := white * drop
		var s := 0.0
		match kind:
			"light":
				s = (white - low) * 0.12 + (tick - drop_low) * 0.5
			"heavy":
				s = pink * 0.6 + brown * 0.35 + tick * 0.3
			"roof":
				# On a roof: dull ticks, and the odd drip off the gutter plinking into a puddle
				if rng.randf() < 1.5 / RAIN_MIX_RATE:
					drip_env = 0.35
					drip_hz = rng.randf_range(900.0, 2200.0)
				drip_phase += drip_hz / RAIN_MIX_RATE
				drip_hz *= 0.99985
				drip_env *= 0.9996
				s = drop_low * 0.9 + brown * 0.2 + sin(drip_phase * TAU) * drip_env
		drop_low += (tick - drop_low) * 0.12
		samples[frame] = s
	return samples

# Rain on the canal: drops falling one by one over a faint wash, half of them ringing a bubble that rises as it dies
static func _canal_side(frames: int, side_seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = side_seed
	var samples := PackedFloat32Array()
	samples.resize(frames)
	var smooth := 0.0
	var smoother := 0.0
	var rumble := 0.0
	for frame in frames:
		smooth += (rng.randf_range(-1.0, 1.0) - smooth) * 0.16
		smoother += (smooth - smoother) * 0.16
		rumble += (smoother - rumble) * 0.03
		samples[frame] = (smoother - rumble) * 0.05
	for drop in int(frames / RAIN_MIX_RATE * CANAL_DROPS_PER_SECOND):
		_add_canal_drop(samples, rng.randi_range(0, frames - 1), rng)
	return samples

static func _add_canal_drop(samples: PackedFloat32Array, at: int, rng: RandomNumberGenerator) -> void:
	var loudness := 0.04 + 0.4 * pow(rng.randf(), 3.0)
	var rings := rng.randf() < 0.55
	var bubble_hz := 450.0 * pow(4.0, rng.randf())
	var bubble_decay := rng.randf_range(0.008, 0.022)
	var phase := 0.0
	var tick := 0.0
	for frame in mini(int(0.12 * RAIN_MIX_RATE), samples.size() - at):
		var seconds := frame / RAIN_MIX_RATE
		tick += (rng.randf_range(-1.0, 1.0) - tick) * 0.2
		var s := tick * exp(-seconds / 0.004) * minf(seconds / 0.0008, 1.0) * 0.9
		var ringing := seconds - 0.008
		if rings and ringing > 0.0:
			phase += bubble_hz * (1.0 + ringing * 3.0) / RAIN_MIX_RATE
			s += sin(phase * TAU) * exp(-ringing / bubble_decay) * minf(ringing / 0.002, 1.0) * 0.7
		samples[at + frame] += s * loudness

# The city's hum, at 110 Hz with two harmonics so small speakers can carry it
static func hum_loop() -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	for frame in int(HUM_LOOP_SECONDS * MIX_RATE):
		var t := frame / MIX_RATE
		samples.append((sin(TAU * HUM_HZ * t) + sin(TAU * HUM_HZ * 2.0 * t) * 0.5 + sin(TAU * HUM_HZ * 3.0 * t) * 0.25) * 0.45)
	return _to_wav(samples, true)

# Thunder: a bright crack, then a low roll that swells two or three times as it goes on, and dies away
static func thunder() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1888
	var samples := PackedFloat32Array()
	var brown := 0.0
	var low := 0.0
	var swells := [[0.25, 1.0], [1.1, 0.7], [2.2, 0.45]]  # [seconds in, how strong]
	for frame in int(THUNDER_SECONDS * MIX_RATE):
		var seconds := frame / MIX_RATE
		var white := rng.randf() * 2.0 - 1.0
		brown = clampf(brown + white * 0.05, -1.0, 1.0) * 0.996
		low += (brown - low) * 0.08
		var crack := white * exp(-seconds * 30.0) * minf(seconds / 0.002, 1.0)
		var roll := 0.0
		for swell: Array in swells:
			var since: float = seconds - swell[0]
			if since > -0.3:
				roll += swell[1] * exp(-pow(since / 0.6, 2.0)) if since < 0.0 else swell[1] * exp(-since * 1.4)
		samples.append(crack * 0.7 + low * roll * 3.0)
	return _to_wav(_fade_out(samples), false)

const PLACE_LOOP_SECONDS := 4.0

# Seamless loops for SoundEmitters
static func place_loop(kind: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var loop_frames := int(PLACE_LOOP_SECONDS * MIX_RATE)
	var frame_count := loop_frames + int(LOOP_CROSSFADE_SECONDS * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(frame_count)
	var low := 0.0
	var band := 0.0
	var phase := 0.0
	# Events through the loop: [start second, pitch, length]
	var events := []
	for k in rng.randi_range(5, 9):
		events.append([rng.randf_range(0.0, PLACE_LOOP_SECONDS - 0.6), rng.randf_range(0.0, 1.0), rng.randf_range(0.08, 0.5)])
	for frame in frame_count:
		var t := frame / MIX_RATE
		var white := rng.randf() * 2.0 - 1.0
		low += (white - low) * 0.02
		band += (white - band) * 0.35
		var v := 0.0
		match kind:
			"neon":
				var hum := sin(TAU * 120.0 * t) * 0.5 + sin(TAU * 240.0 * t) * 0.25 + sin(TAU * 360.0 * t) * 0.12
				v = hum * (0.8 + 0.2 * sin(TAU * 0.5 * t)) * 0.35 + band * 0.04
			"sizzle":
				var crackle := white * (1.0 if rng.randf() < 0.02 else 0.15)
				v = (band - low) * 0.35 + crackle * 0.4
			"arcade":
				for e: Array in events:
					var since: float = t - e[0]
					if since >= 0.0 and since < e[2] * 0.5:
						var hz: float = 330.0 * pow(2.0, floor(e[1] * 12.0) / 6.0)
						v += signf(sin(TAU * hz * since)) * 0.18 * (1.0 - since / (e[2] * 0.5))
			"roar":
				v = low * 2.4 + band * 0.12
			"gulls":
				for e: Array in events.slice(0, 3):
					var since: float = t - e[0]
					if since >= 0.0 and since < 0.45:
						var hz: float = lerpf(1900.0, 1100.0, since / 0.45) * (0.9 + 0.2 * e[1])
						phase += hz / MIX_RATE
						v += sin(TAU * phase) * sin(PI * since / 0.45) * 0.3
				v += low * 0.4
			"city":
				var rumble := low * 1.6 * (0.6 + 0.4 * sin(TAU * 0.25 * t))
				var pa := 0.0
				if t > 1.4 and t < 2.4:
					pa = (sin(TAU * 523.0 * t) + sin(TAU * 659.0 * t) * 0.6) * 0.06 * sin(PI * (t - 1.4))
				v = rumble + pa
		samples[frame] = v
	return _to_wav(_fold_into_loop(samples, loop_frames), true)

static func _fold_into_loop(samples: PackedFloat32Array, loop_frames: int) -> PackedFloat32Array:
	var looped := samples.slice(0, loop_frames)
	var crossfade_frames := samples.size() - loop_frames
	for frame in crossfade_frames:
		var start_weight := float(frame) / crossfade_frames
		looped[frame] = samples[frame] * start_weight + samples[loop_frames + frame] * (1.0 - start_weight)
	return looped

static func _to_wav(samples: PackedFloat32Array, loops: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for frame in samples.size():
		data.encode_s16(frame * 2, int(clampf(samples[frame], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = int(MIX_RATE)
	wav.data = data
	if loops:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav
