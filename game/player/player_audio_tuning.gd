class_name PlayerAudioTuning
extends Resource
## Player footsteps, landing thuds and breathing. Edit player_audio_tuning.tres. These are fixed
## game sounds, not player options; they play on the SFX bus (the Sound effects volume).

@export_group("Footsteps")
## One is picked at random per step, never the same twice in a row.
@export var steps: Array[AudioStream] = []
## Step level at full sprint, dB.
@export var step_volume_db: float = -8.0
## Step level at a slow walk (speed fraction 0) relative to full sprint, dB.
@export var step_quiet_db: float = -10.0
## Random pitch spread per step (0.08 = ±8 %).
@export var step_pitch_jitter: float = 0.08

@export_group("Landing")
@export var land: AudioStream
## Landing level at land_full_fall_speed or more, dB.
@export var land_volume_db: float = -4.0
## Falls slower than this make no landing sound (normal steps cover them), m/s.
@export var land_min_fall_speed: float = 3.0
## Fall speed for the full landing level, m/s.
@export var land_full_fall_speed: float = 12.0
## Level at land_min_fall_speed relative to full, dB.
@export var land_quiet_db: float = -12.0

@export_group("Breathing")
## Calm loop, heard when rested.
@export var breath_calm: AudioStream
## Heavy panting loop, faded in as exertion builds.
@export var breath_heavy: AudioStream
@export var breath_calm_volume_db: float = -22.0
@export var breath_heavy_volume_db: float = -12.0
## Moving faster than this fraction of run_speed builds exertion; slower recovers.
@export_range(0.0, 1.0) var exertion_speed_fraction: float = 0.7
## Exertion gained per second at full sprint (1 = fully winded after 1 s), 1/s.
@export var exertion_rise_rate: float = 0.12
## Exertion lost per second while slow or standing, 1/s.
@export var exertion_recover_rate: float = 0.08
## How quickly breathing fades out on death and back in on respawn, 1/s.
@export var breath_fade_rate: float = 3.0
