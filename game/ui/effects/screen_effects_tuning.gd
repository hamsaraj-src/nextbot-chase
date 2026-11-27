class_name ScreenEffectsTuning
extends Resource
## Full-screen feedback values: fades, the danger vignette, and the catch hit. Edit
## screen_effects_tuning.tres. Not a HUD: nothing here stays on screen during normal play.

@export_group("Fades")
## Black held for this many frames when a level starts, so no half-loaded frame shows.
@export var start_hold_frames: int = 3
@export var start_fade_time: float = 0.6
## Before a respawn the screen goes black over this long (ending as the respawn happens), s.
@export var respawn_fade_out_time: float = 0.35
## After the respawn the level fades back in over this long, s.
@export var respawn_fade_in_time: float = 0.5

@export_group("Danger vignette")
## A red glow at the screen edges grows as the nearest bot closes from start to full distance, m.
@export var danger_start_distance: float = 14.0
@export var danger_full_distance: float = 4.0
## Vignette opacity at full danger (0..1).
@export_range(0.0, 1.0) var danger_max_alpha: float = 0.55
## Heartbeat-like pulse on top of the vignette, beats per second at full danger.
@export var danger_pulse_rate: float = 2.2
## Share of the opacity that pulses (0 = steady).
@export_range(0.0, 1.0) var danger_pulse_depth: float = 0.3
## How quickly the vignette follows changes, 1/s.
@export var danger_blend_rate: float = 6.0

@export_group("Catch hit")
## Red flash opacity on catch, and how long it takes to clear, s.
@export_range(0.0, 1.0) var flash_alpha: float = 0.6
@export var flash_time: float = 0.45
## Camera shake: offset in metres at the start, decaying to 0 over shake_time, s.
@export var shake_amount: float = 0.12
@export var shake_time: float = 0.4
@export var sting: AudioStream
@export var sting_volume_db: float = -2.0
