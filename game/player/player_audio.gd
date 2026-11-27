class_name PlayerAudio
extends Node
## The player's own sounds: footsteps (driven by BodyRig.stepped), landing thuds (BodyRig.landed)
## and breathing that turns from calm to heavy panting the longer you sprint. Non-positional,
## on the SFX bus. Values in PlayerAudioTuning. Avoids autoload names: the level builders
## compile this script in --script mode.

const SFX_BUS: StringName = &"SFX"
const SILENT_DB: float = -80.0
const SILENT_AUDIO_DRIVER: String = "Dummy"

@export var tuning: PlayerAudioTuning

## 0 = rested, 1 = fully winded.
var exertion: float = 0.0

var _steps: AudioStreamPlayer
var _land: AudioStreamPlayer
var _breath_calm: AudioStreamPlayer
var _breath_heavy: AudioStreamPlayer
var _breath_level: float = 1.0
var _last_step: int = -1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_steps = _new_player("Steps")
	_land = _new_player("Land")
	_land.stream = tuning.land
	_breath_calm = _new_player("BreathCalm")
	_breath_calm.stream = tuning.breath_calm
	_breath_heavy = _new_player("BreathHeavy")
	_breath_heavy.stream = tuning.breath_heavy
	_set_breath_volumes()
	if _can_play():
		_breath_calm.play()
		_breath_heavy.play()


## Called by the player every frame. `speed_fraction` is horizontal speed / run_speed.
func update(delta: float, speed_fraction: float, alive: bool) -> void:
	exertion = exertion_step(exertion, speed_fraction if alive else 0.0, delta, tuning)
	var target_level: float = 1.0 if alive else 0.0
	_breath_level = lerpf(_breath_level, target_level, 1.0 - exp(-tuning.breath_fade_rate * delta))
	_set_breath_volumes()


func play_step(speed_fraction: float) -> void:
	if tuning.steps.is_empty() or not _can_play():
		return
	_last_step = pick_step(tuning.steps.size(), _last_step, _rng)
	_steps.stream = tuning.steps[_last_step]
	_steps.volume_db = step_volume_db(speed_fraction, tuning)
	_steps.pitch_scale = 1.0 + _rng.randf_range(-tuning.step_pitch_jitter, tuning.step_pitch_jitter)
	_steps.play()


func play_land(fall_speed: float) -> void:
	if fall_speed < tuning.land_min_fall_speed or not _can_play():
		return
	_land.volume_db = land_volume_db(fall_speed, tuning)
	_land.pitch_scale = 1.0 + _rng.randf_range(-tuning.step_pitch_jitter, tuning.step_pitch_jitter)
	_land.play()


# --- Maths (static so tests can call them) ---

## Exertion after `delta` s: builds while faster than the threshold (more the faster), recovers
## otherwise. Clamped to 0..1.
static func exertion_step(current: float, speed_fraction: float, delta: float, t: PlayerAudioTuning) -> float:
	if speed_fraction > t.exertion_speed_fraction:
		return minf(current + t.exertion_rise_rate * speed_fraction * delta, 1.0)
	return maxf(current - t.exertion_recover_rate * delta, 0.0)


## (calm, heavy) linear gains for an exertion level: an equal-power crossfade.
static func breath_gains(level: float) -> Vector2:
	var x: float = clampf(level, 0.0, 1.0)
	return Vector2(cos(x * PI * 0.5), sin(x * PI * 0.5))


static func step_volume_db(speed_fraction: float, t: PlayerAudioTuning) -> float:
	return t.step_volume_db + lerpf(t.step_quiet_db, 0.0, clampf(speed_fraction, 0.0, 1.0))


static func land_volume_db(fall_speed: float, t: PlayerAudioTuning) -> float:
	var span: float = maxf(t.land_full_fall_speed - t.land_min_fall_speed, 0.001)
	var x: float = clampf((fall_speed - t.land_min_fall_speed) / span, 0.0, 1.0)
	return t.land_volume_db + lerpf(t.land_quiet_db, 0.0, x)


## Random index in 0..count-1 that differs from `previous` when there is a choice.
static func pick_step(count: int, previous: int, rng: RandomNumberGenerator) -> int:
	if count <= 1:
		return 0
	var index: int = rng.randi_range(0, count - 2)
	return index + 1 if index >= previous and previous >= 0 else index


func _set_breath_volumes() -> void:
	var gains: Vector2 = breath_gains(exertion) * _breath_level
	_breath_calm.volume_db = tuning.breath_calm_volume_db + linear_to_db(gains.x) if gains.x > 0.0 else SILENT_DB
	_breath_heavy.volume_db = tuning.breath_heavy_volume_db + linear_to_db(gains.y) if gains.y > 0.0 else SILENT_DB


func _can_play() -> bool:
	return AudioServer.get_driver_name() != SILENT_AUDIO_DRIVER


func _new_player(player_name: String) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = player_name
	player.bus = SFX_BUS
	add_child(player)
	return player
