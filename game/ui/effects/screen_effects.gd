class_name ScreenEffects
extends CanvasLayer
## Full-screen feedback in a level: fade in at start, fade out/in around each respawn (no hard
## cut), a red edge vignette that pulses as the nearest bot closes in, and a catch hit (red flash,
## camera shake, sting). Listens to Events; values in ScreenEffectsTuning.

const SFX_BUS: StringName = &"SFX"
const SILENT_AUDIO_DRIVER: String = "Dummy"

@export var tuning: ScreenEffectsTuning
## Same resource the death sequence uses, for the respawn delay.
@export var death_tuning: DeathTuning

var _danger: float = 0.0
var _time: float = 0.0
var _shake_left: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _fade_tween: Tween
var _sting_player: AudioStreamPlayer

@onready var _vignette: TextureRect = $Vignette
@onready var _flash: ColorRect = $Flash
@onready var _fade: ColorRect = $Fade


func _ready() -> void:
	_rng.randomize()
	_vignette.modulate.a = 0.0
	_flash.modulate.a = 0.0
	_fade.modulate.a = 1.0
	_sting_player = AudioStreamPlayer.new()
	_sting_player.bus = SFX_BUS
	_sting_player.stream = tuning.sting
	_sting_player.volume_db = tuning.sting_volume_db
	add_child(_sting_player)
	Events.life_lost.connect(_on_life_lost)
	Events.player_respawned.connect(_on_player_respawned)
	_fade_in_after_start()


func _process(delta: float) -> void:
	_time += delta
	var player: Player = get_tree().get_first_node_in_group("player") as Player
	var target: float = 0.0
	if player and player.is_alive:
		target = danger_level(_nearest_bot_distance(player.global_position),
				tuning.danger_start_distance, tuning.danger_full_distance)
	_danger = lerpf(_danger, target, 1.0 - exp(-tuning.danger_blend_rate * delta))
	_vignette.modulate.a = vignette_alpha(_danger, _time, tuning)
	_update_shake(delta)


## 0..1 danger for a bot `distance` m away: 0 beyond `start`, 1 within `full`, eased between.
static func danger_level(distance: float, start: float, full: float) -> float:
	if distance >= start:
		return 0.0
	if distance <= full or start <= full:
		return 1.0
	var t: float = (start - distance) / (start - full)
	return t * t


## Vignette opacity for a danger level at time `time`, with a pulse that quickens as danger grows.
static func vignette_alpha(danger: float, time: float, t: ScreenEffectsTuning) -> float:
	if danger <= 0.0:
		return 0.0
	var pulse: float = 0.5 + 0.5 * sin(TAU * t.danger_pulse_rate * danger * time)
	return t.danger_max_alpha * danger * (1.0 - t.danger_pulse_depth * pulse)


func _nearest_bot_distance(from: Vector3) -> float:
	var nearest: float = INF
	for node: Node in get_tree().get_nodes_in_group("nextbots"):
		nearest = minf(nearest, (node as Node3D).global_position.distance_to(from))
	return nearest


func _fade_in_after_start() -> void:
	for _i: int in tuning.start_hold_frames:
		await get_tree().process_frame
	# A catch in the first frames already owns the fade (out, then in on respawn).
	if _fade_tween and _fade_tween.is_valid():
		return
	_fade_to(0.0, tuning.start_fade_time)


func _on_life_lost(lives_left: int) -> void:
	_flash.modulate.a = tuning.flash_alpha
	create_tween().tween_property(_flash, "modulate:a", 0.0, tuning.flash_time)
	_shake_left = tuning.shake_time
	if AudioServer.get_driver_name() != SILENT_AUDIO_DRIVER:
		_sting_player.play()
	if lives_left > 0:
		# Go black just as the death cam ends, so the respawn isn't a hard cut.
		var wait: float = maxf(death_tuning.respawn_delay - tuning.respawn_fade_out_time, 0.0)
		_kill_fade()
		_fade_tween = create_tween()
		_fade_tween.tween_interval(wait)
		_fade_tween.tween_property(_fade, "modulate:a", 1.0, tuning.respawn_fade_out_time)


func _on_player_respawned(_player: Node3D) -> void:
	_fade_to(0.0, tuning.respawn_fade_in_time)


func _fade_to(alpha: float, time: float) -> void:
	_kill_fade()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade, "modulate:a", alpha, time)


func _kill_fade() -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()


func _update_shake(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	if _shake_left <= 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		return
	_shake_left = maxf(_shake_left - delta, 0.0)
	var amount: float = tuning.shake_amount * (_shake_left / tuning.shake_time)
	camera.h_offset = _rng.randf_range(-amount, amount)
	camera.v_offset = _rng.randf_range(-amount, amount)
