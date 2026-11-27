extends SceneTree
## Generates the original placeholder music and menu sounds as 16-bit mono WAVs. Everything is
## synthesised here (sines, bells, filtered noise), so there is nothing to license.
##   "$GODOT" --headless --path . --script res://assets/audio/build_placeholder_audio.gd
## Then run the import; music files loop via edit/loop_mode=2 in their .import files.

const RATE: int = 22050
const PEAK: float = 0.8
const LOOP_BLEND_SECONDS: float = 2.0

const MENU_THEME: String = "res://assets/audio/music/placeholder_menu_theme.wav"
const AMBIENT: String = "res://assets/audio/music/placeholder_ambient_drone.wav"
const UI_CLICK: String = "res://assets/audio/sfx/placeholder_ui_click.wav"
const UI_HOVER: String = "res://assets/audio/sfx/placeholder_ui_hover.wav"

## A minor pentatonic, A4 to A5, for the menu's music-box notes.
const BELL_NOTES: Array[float] = [440.0, 523.25, 587.33, 659.25, 783.99, 880.0]


func _initialize() -> void:
	_save(MENU_THEME, _loop(_menu_theme(24.0 + LOOP_BLEND_SECONDS)))
	_save(AMBIENT, _loop(_ambient(20.0 + LOOP_BLEND_SECONDS)))
	_save(UI_CLICK, _click())
	_save(UI_HOVER, _hover())
	quit()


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


## Folds the last LOOP_BLEND_SECONDS onto the start so the file loops without a click.
func _loop(samples: PackedFloat32Array) -> PackedFloat32Array:
	var blend: int = int(LOOP_BLEND_SECONDS * RATE)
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
