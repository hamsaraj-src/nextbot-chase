extends SceneTree
## Generates the original placeholder music and menu sounds as 16-bit mono WAVs. Everything is
## synthesised here (sines, bells, filtered noise), so there is nothing to license.
##   "$GODOT" --headless --path . --script res://assets/audio/build_placeholder_audio.gd
## Then run the import; every file in LOOPING loops via edit/loop_mode=2 in its .import file.

const RATE: int = 22050
const PEAK: float = 0.8
const LOOP_BLEND_SECONDS: float = 2.0

const MENU_THEME: String = "res://assets/audio/music/placeholder_menu_theme.wav"
const AMBIENT: String = "res://assets/audio/music/placeholder_ambient_drone.wav"
const GARAGE: String = "res://assets/audio/music/placeholder_garage_ambience.wav"
const UI_CLICK: String = "res://assets/audio/sfx/placeholder_ui_click.wav"
const UI_HOVER: String = "res://assets/audio/sfx/placeholder_ui_hover.wav"
const BOT_GRINNER: String = "res://assets/audio/sfx/placeholder_bot_grinner.wav"
const BOT_CYCLOPS: String = "res://assets/audio/sfx/placeholder_bot_cyclops.wav"
const BOT_GHOST: String = "res://assets/audio/sfx/placeholder_bot_ghost.wav"
const STEP_PREFIX: String = "res://assets/audio/sfx/placeholder_step_%d.wav"
const STEP_VARIANTS: int = 4
const LAND: String = "res://assets/audio/sfx/placeholder_land.wav"
const BREATH_CALM: String = "res://assets/audio/sfx/placeholder_breath_calm.wav"
const BREATH_HEAVY: String = "res://assets/audio/sfx/placeholder_breath_heavy.wav"
const CATCH_STING: String = "res://assets/audio/sfx/placeholder_catch_sting.wav"
## Files whose .import must set edit/loop_mode=2.
const LOOPING: Array[String] = [MENU_THEME, AMBIENT, GARAGE, BOT_GRINNER, BOT_CYCLOPS, BOT_GHOST,
		BREATH_CALM, BREATH_HEAVY]
## Short loops blend less so their rhythm survives the seam.
const SHORT_LOOP_BLEND_SECONDS: float = 0.4

## A minor pentatonic, A4 to A5, for the menu's music-box notes.
const BELL_NOTES: Array[float] = [440.0, 523.25, 587.33, 659.25, 783.99, 880.0]


func _initialize() -> void:
	_save(MENU_THEME, _loop(_menu_theme(24.0 + LOOP_BLEND_SECONDS)))
	_save(AMBIENT, _loop(_ambient(20.0 + LOOP_BLEND_SECONDS)))
	_save(GARAGE, _loop(_garage(20.0 + LOOP_BLEND_SECONDS)))
	_save(UI_CLICK, _click())
	_save(UI_HOVER, _hover())
	_save(BOT_GRINNER, _loop(_grinner(3.2 + SHORT_LOOP_BLEND_SECONDS), SHORT_LOOP_BLEND_SECONDS))
	_save(BOT_CYCLOPS, _loop(_cyclops(4.0 + SHORT_LOOP_BLEND_SECONDS), SHORT_LOOP_BLEND_SECONDS))
	_save(BOT_GHOST, _loop(_ghost(4.0 + SHORT_LOOP_BLEND_SECONDS), SHORT_LOOP_BLEND_SECONDS))
	for i: int in STEP_VARIANTS:
		_save(STEP_PREFIX % (i + 1), _step(100 + i))
	_save(LAND, _land())
	_save(BREATH_CALM, _loop(_breath(false, 14.4 + SHORT_LOOP_BLEND_SECONDS), SHORT_LOOP_BLEND_SECONDS))
	_save(BREATH_HEAVY, _loop(_breath(true, 12.0 + SHORT_LOOP_BLEND_SECONDS), SHORT_LOOP_BLEND_SECONDS))
	_save(CATCH_STING, _sting())
	quit()


# --- Nextbot voices: one distinct loop per bot ---

## Grinner: a high, wobbly giggle in bursts of "ha" syllables, each burst falling in pitch.
func _grinner(seconds: float) -> PackedFloat32Array:
	var count: int = int(seconds * RATE)
	var out: PackedFloat32Array = _silence(count)
	var syllable: float = 0.14
	var bursts: Array[Vector2] = [Vector2(0.05, 340.0), Vector2(1.65, 300.0)]  # (start s, start pitch)
	for burst: Vector2 in bursts:
		for k: int in 6:
			var start: float = burst.x + k * syllable
			var pitch: float = burst.y * pow(0.94, k)
			var first: int = int(start * RATE)
			var length: int = int(syllable * 0.8 * RATE)
			var phase: float = 0.0
			for j: int in length:
				if first + j >= count:
					break
				var t: float = float(j) / RATE
				var f: float = pitch + 18.0 * sin(TAU * 7.0 * t)
				phase += TAU * f / RATE
				var tone: float = 0.0
				for h: int in range(1, 7):
					tone += sin(phase * h) / h * (1.4 if h == 3 else 1.0)
				var envelope: float = sin(PI * t / (syllable * 0.8))
				out[first + j] += tanh(tone * 1.6) * envelope * 0.6
	return out


## Cyclops: a low two-voice growl that breathes in and out, with a rough flutter.
func _cyclops(seconds: float) -> PackedFloat32Array:
	var count: int = int(seconds * RATE)
	var out: PackedFloat32Array = _silence(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 33
	var rumble: float = 0.0
	for i: int in count:
		var t: float = float(i) / RATE
		var saw: float = 0.0
		for h: int in range(1, 13):
			saw += (sin(TAU * 48.0 * h * t) + 0.8 * sin(TAU * 51.0 * h * t)) / h
		var breathe: float = 0.55 + 0.45 * sin(TAU * 0.5 * t)
		var flutter: float = 0.75 + 0.25 * sin(TAU * 23.0 * t)
		rumble = lerpf(rumble, rng.randf_range(-1.0, 1.0), 0.02)
		out[i] = tanh(saw * 0.5) * breathe * flutter + rumble * 0.6
	return out


## Ghost: a high wail sliding up and down with vibrato, over breathy air.
func _ghost(seconds: float) -> PackedFloat32Array:
	var count: int = int(seconds * RATE)
	var out: PackedFloat32Array = _silence(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 44
	var phase: float = 0.0
	var air: Vector3 = Vector3.ZERO  # Band-pass filter state.
	for i: int in count:
		var t: float = float(i) / RATE
		var f: float = 520.0 + 180.0 * sin(TAU * t / 2.0) + 8.0 * sin(TAU * 5.5 * t)
		phase += TAU * f / RATE
		var swell: float = 0.6 + 0.4 * sin(TAU * t / 4.0)
		air = _bandpass(air, rng.randf_range(-1.0, 1.0), f * 2.0, 0.3)
		out[i] = (sin(phase) + 0.2 * sin(phase * 1.5)) * swell + air.y * 0.5
	return out


## Catch sting: a noise slam and a clashing, falling chord that rings out.
func _sting() -> PackedFloat32Array:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 99
	var count: int = int(0.9 * RATE)
	var out: PackedFloat32Array = _silence(count)
	var phases: Array[float] = [0.0, 0.0, 0.0]
	var bases: Array[float] = [220.0, 233.08, 311.13]  # A3, A#3, D#4: a minor second and a tritone.
	var slam: Vector3 = Vector3.ZERO
	for i: int in count:
		var t: float = float(i) / RATE
		var bend: float = lerpf(1.0, 0.82, minf(t / 0.6, 1.0))
		var chord: float = 0.0
		for k: int in bases.size():
			phases[k] += TAU * bases[k] * bend / RATE
			chord += sin(phases[k]) + 0.4 * sin(phases[k] * 2.0)
		slam = _bandpass(slam, rng.randf_range(-1.0, 1.0), 700.0, 0.8)
		out[i] = tanh(chord * 0.7) * exp(-t * 4.0) + slam.y * exp(-t * 18.0) * 1.5
	return out


# --- Player ---

## One footstep: a soft low thud plus a short scuff. `variant` seeds the small differences.
func _step(variant: int) -> PackedFloat32Array:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = variant
	var count: int = int(0.18 * RATE)
	var out: PackedFloat32Array = _silence(count)
	var base: float = rng.randf_range(95.0, 125.0)
	var scuff_centre: float = rng.randf_range(1800.0, 3000.0)
	var phase: float = 0.0
	var scuff: Vector3 = Vector3.ZERO
	for i: int in count:
		var t: float = float(i) / RATE
		phase += TAU * lerpf(base, base * 0.55, minf(t / 0.06, 1.0)) / RATE
		scuff = _bandpass(scuff, rng.randf_range(-1.0, 1.0), scuff_centre, 0.5)
		out[i] = sin(phase) * exp(-t * 32.0) + scuff.y * exp(-maxf(t - 0.004, 0.0) * 55.0) * 0.6
	return out


## Landing from a jump or drop: a heavier thud and a second scuff as the weight settles.
func _land() -> PackedFloat32Array:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77
	var count: int = int(0.38 * RATE)
	var out: PackedFloat32Array = _silence(count)
	var phase: float = 0.0
	var dust: Vector3 = Vector3.ZERO
	for i: int in count:
		var t: float = float(i) / RATE
		phase += TAU * lerpf(90.0, 42.0, minf(t / 0.12, 1.0)) / RATE
		dust = _bandpass(dust, rng.randf_range(-1.0, 1.0), 900.0, 0.6)
		var settle: float = exp(-maxf(t - 0.07, 0.0) * 30.0) if t >= 0.07 else 0.0
		out[i] = sin(phase) * exp(-t * 13.0) + dust.y * (exp(-t * 26.0) + settle * 0.7) * 0.7
	return out


## Breathing loop made of band-passed noise: an "hhh" inhale then a lower, louder exhale.
## Heavy breathing is faster, louder and has a faint voiced pant in the exhale.
func _breath(heavy: bool, seconds: float) -> PackedFloat32Array:
	var count: int = int(seconds * RATE)
	var out: PackedFloat32Array = _silence(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 55 if heavy else 66
	var cycle: float = 0.75 if heavy else 3.6
	var inhale: Vector2 = Vector2(0.0, 0.3) if heavy else Vector2(0.0, 1.3)  # (start, length) in cycle
	var exhale: Vector2 = Vector2(0.33, 0.37) if heavy else Vector2(1.5, 1.7)
	var state_in: Vector3 = Vector3.ZERO
	var state_out: Vector3 = Vector3.ZERO
	for i: int in count:
		var t: float = float(i) / RATE
		var c: float = fmod(t, cycle)
		var noise: float = rng.randf_range(-1.0, 1.0)
		state_in = _bandpass(state_in, noise, 1900.0 if heavy else 1600.0, 0.45)
		state_out = _bandpass(state_out, noise, 1100.0 if heavy else 900.0, 0.45)
		var in_env: float = _breath_envelope(c, inhale)
		var out_env: float = _breath_envelope(c, exhale)
		var sample: float = state_in.y * in_env * (0.6 if heavy else 0.35) \
				+ state_out.y * out_env * (0.9 if heavy else 0.5)
		if heavy:
			sample += sin(TAU * 160.0 * t) * out_env * 0.06
		out[i] = sample
	return out


## Smooth hump (sin squared) over [start, start + length], zero elsewhere.
func _breath_envelope(t: float, span: Vector2) -> float:
	if t < span.x or t > span.x + span.y:
		return 0.0
	var s: float = sin(PI * (t - span.x) / span.y)
	return s * s


## State-variable filter step; returns (low, band, high) and is fed back as the next state.
func _bandpass(state: Vector3, input: float, centre: float, damping: float) -> Vector3:
	var f: float = 2.0 * sin(PI * minf(centre, RATE * 0.25) / RATE)
	var low: float = state.x + f * state.y
	var high: float = input - low - damping * state.y
	var band: float = state.y + f * high
	return Vector3(low, band, high)


## Slow eerie theme: detuned low drone, quiet minor pad with tremolo, sparse detuned bells, air.
func _menu_theme(seconds: float) -> PackedFloat32Array:
	var count: int = int(seconds * RATE)
	var out: PackedFloat32Array = _silence(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var noise_state: float = 0.0
	for i: int in count:
		var t: float = float(i) / RATE
		var swell: float = 0.75 + 0.25 * sin(TAU * t / 12.0)
		var drone: float = sin(TAU * 55.0 * t) * 0.5 + sin(TAU * 82.41 * t) * 0.3 \
				+ sin(TAU * 110.0 * t) * 0.12 + sin(TAU * 110.35 * t) * 0.12
		var tremolo: float = 0.6 + 0.4 * sin(TAU * t / 6.0)
		var pad: float = (sin(TAU * 220.0 * t) + sin(TAU * 261.63 * t) + sin(TAU * 329.63 * t)) * 0.05 * tremolo
		noise_state = lerpf(noise_state, rng.randf_range(-1.0, 1.0), 0.04)
		out[i] = drone * 0.35 * swell + pad + noise_state * 0.12
	var bell_time: float = 1.0
	while bell_time < seconds - 3.0:
		if rng.randf() < 0.7:
			var note: float = BELL_NOTES[rng.randi_range(0, BELL_NOTES.size() - 1)] * 0.994
			_add_bell(out, bell_time, note, 0.16, 2.8)
		bell_time += 1.5
	return out


## In-game bed: mains hum with harmonics (fluorescent buzz), low rumble, slow dissonant swell.
func _ambient(seconds: float) -> PackedFloat32Array:
	var count: int = int(seconds * RATE)
	var out: PackedFloat32Array = _silence(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var rumble: float = 0.0
	for i: int in count:
		var t: float = float(i) / RATE
		var hum: float = sin(TAU * 50.0 * t) * 0.25 + sin(TAU * 100.0 * t) * 0.18 \
				+ sin(TAU * 150.0 * t) * 0.06 + sin(TAU * 200.0 * t) * 0.03
		var flicker: float = 0.85 + 0.15 * sin(TAU * t / 2.5)
		rumble = lerpf(rumble, rng.randf_range(-1.0, 1.0), 0.01)
		var swell: float = maxf(sin(TAU * t / 10.0), 0.0)
		var tension: float = (sin(TAU * 73.42 * t) + sin(TAU * 103.83 * t)) * 0.12 * swell
		out[i] = hum * flicker + rumble * 0.5 + tension
	return out


## Night garage: gusting wind, a faint electrical hum, distant water drips.
func _garage(seconds: float) -> PackedFloat32Array:
	var count: int = int(seconds * RATE)
	var out: PackedFloat32Array = _silence(count)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var wind: float = 0.0
	var wind_low: float = 0.0
	for i: int in count:
		var t: float = float(i) / RATE
		var gust: float = 0.35 + 0.4 * maxf(sin(TAU * t / 10.0), 0.0) + 0.25 * maxf(sin(TAU * t / 5.0 + 1.3), 0.0)
		wind = lerpf(wind, rng.randf_range(-1.0, 1.0), 0.08)
		wind_low = lerpf(wind_low, wind, 0.05)
		var hum: float = sin(TAU * 60.0 * t) * 0.04 + sin(TAU * 120.0 * t) * 0.02
		out[i] = wind_low * gust * 2.2 + hum
	var drip_time: float = 1.3
	while drip_time < seconds - 2.0:
		_add_bell(out, drip_time, rng.randf_range(1400.0, 2100.0), 0.05, 0.25)
		drip_time += rng.randf_range(1.8, 4.2)
	return out


## Short soft tick with a falling pitch.
func _click() -> PackedFloat32Array:
	var count: int = int(0.09 * RATE)
	var out: PackedFloat32Array = _silence(count)
	var phase: float = 0.0
	for i: int in count:
		var t: float = float(i) / RATE
		phase += TAU * lerpf(900.0, 380.0, t / 0.09) / RATE
		out[i] = sin(phase) * exp(-t * 45.0)
	return out


## Very short high blip.
func _hover() -> PackedFloat32Array:
	var count: int = int(0.04 * RATE)
	var out: PackedFloat32Array = _silence(count)
	for i: int in count:
		var t: float = float(i) / RATE
		out[i] = sin(TAU * 1500.0 * t) * exp(-t * 110.0)
	return out


## Bell: fundamental plus inharmonic partials with exponential decay.
func _add_bell(out: PackedFloat32Array, start: float, frequency: float, gain: float, decay: float) -> void:
	var first: int = int(start * RATE)
	var length: int = mini(int(decay * 2.0 * RATE), out.size() - first)
	for j: int in length:
		var t: float = float(j) / RATE
		var tone: float = sin(TAU * frequency * t) + 0.35 * sin(TAU * frequency * 2.76 * t) \
				+ 0.15 * sin(TAU * frequency * 5.4 * t)
		out[first + j] += tone * gain * exp(-t * 3.0 / decay)


## Folds the last `blend_seconds` onto the start so the file loops without a click.
func _loop(samples: PackedFloat32Array, blend_seconds: float = LOOP_BLEND_SECONDS) -> PackedFloat32Array:
	var blend: int = int(blend_seconds * RATE)
	var length: int = samples.size() - blend
	var out: PackedFloat32Array = samples.slice(0, length)
	for i: int in blend:
		var w: float = float(i) / blend
		out[i] = samples[i] * w + samples[length + i] * (1.0 - w)
	return out


func _silence(count: int) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(count)
	out.fill(0.0)
	return out


func _save(path: String, samples: PackedFloat32Array) -> void:
	var peak: float = 0.0001
	for s: float in samples:
		peak = maxf(peak, absf(s))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i: int in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i] / peak * PEAK, -1.0, 1.0) * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	var error: Error = wav.save_to_wav(ProjectSettings.globalize_path(path))
	print("%s %s (%.1f s)" % ["wrote" if error == OK else "FAILED", path, float(samples.size()) / RATE])
