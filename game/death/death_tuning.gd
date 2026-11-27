class_name DeathTuning
extends Resource
## Death sequence: timing, lives per game, the ragdoll fling, grayscale, muffled audio and the death
## camera (GAME_DESIGN.md §6). Edit death_tuning.tres.

## Seconds from catch to respawn.
@export var respawn_delay: float = 2.2
## Seconds after respawning during which the player can't be caught.
@export var respawn_grace_time: float = 1.0
## Lives per game. Losing the last one shows the game-over screen instead of respawning.
@export var lives_per_game: int = 3

@export_group("Fling")
## Launch speed away from the bot, m/s (random in this range).
@export var fling_speed_min: float = 15.0
@export var fling_speed_max: float = 20.0
## Upward share of the launch (0 = flat, 1 = 45°).
@export var fling_lift: float = 0.55
## Random tumble, rad/s per axis.
@export var fling_spin: float = 6.0
## Damping on every ragdoll part, so it settles within the death cam.
@export var ragdoll_damping: float = 0.4

@export_group("Look and sound")
## Seconds for the world to drain to grey.
@export var grayscale_time: float = 0.15
## Muffle every sound (low-pass on the Master bus) while dead.
@export var muffle_audio: bool = true
@export var muffle_cutoff_hz: float = 900.0

@export_group("Death camera")
## True: the camera rides the ragdoll's head, looking down the body (like the reference video).
## False: a detached camera orbit_distance away and orbit_height above, looking at the body.
@export var death_camera_on_head: bool = true
## Head camera tilt, degrees (negative looks down the body).
@export var head_camera_pitch: float = -45.0
@export var orbit_distance: float = 3.5
@export var orbit_height: float = 1.5
