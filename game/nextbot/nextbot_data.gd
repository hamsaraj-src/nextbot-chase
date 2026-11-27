class_name NextbotData
extends Resource
## One Nextbot's look, sound and stats. One .tres per bot in bots/.

@export_group("Look")
@export var display_name: String = ""
## Flat face image shown on the billboard.
@export var face: Texture2D
## Multiplied over the face colours.
@export var tint: Color = Color.WHITE
## Billboard height, m.
@export var height: float = 2.2
## Width of the soft round shadow under the bot, m.
@export var shadow_size: float = 1.4
## When set, the bot is a 3D cartoon figure (ChaserFigure) instead of the flat face billboard.
@export var figure: ChaserLook
## How quickly a 3D figure turns to face the player, 1/s.
@export var figure_turn_rate: float = 10.0

@export_group("Sound")
## Looping sound, unique per bot: the player's only warning.
@export var sound: AudioStream
@export var sound_pitch: float = 1.0
## Level at full volume (within sound_full_distance), dB.
@export var sound_volume_db: float = 0.0
## Within this distance the sound plays at full volume, m.
@export var sound_full_distance: float = 3.0
## The sound fades smoothly from full to silent between sound_full_distance and this, m.
@export var sound_max_distance: float = 40.0
## Played each time a 3D figure's hands meet; same distance fade as the voice.
@export var clap_sound: AudioStream
@export var clap_volume_db: float = -8.0

@export_group("Chase")
## Straight-line speed, m/s. Instant acceleration, no turn slowdown.
@export var speed: float = 8.5
## Contact radius of the kill zone, m.
@export var kill_radius: float = 1.0
## Seconds between path recalculations.
@export var repath_interval: float = 0.25
## Seconds without progress before teleporting out of view.
@export var stuck_time_before_teleport: float = 2.0
## Moving less than this within stuck_time_before_teleport counts as stuck, m.
@export var stuck_progress_distance: float = 0.5
## Seconds the bot stays in Kill (still moving) before chasing again.
@export var kill_state_duration: float = 2.0

@export_group("Search (off by default)")
## When true the bot can lose the player and switch to Search.
@export var can_lose_target: bool = false
## Seconds without line of sight before switching to Search.
@export var lose_sight_time: float = 8.0
