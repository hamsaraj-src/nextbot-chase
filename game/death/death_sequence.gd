class_name DeathSequence
extends Node
## Catch → death cam → respawn (GAME_DESIGN.md §6): the player freezes and hides, a ragdoll is
## flung away from the bot carrying the death camera, the world drains to grey and sound goes
## muffled; after respawn_delay the ragdoll is removed and everything is restored at PlayerSpawn.
## Each game has tuning.lives_per_game lives; after the last one the delay ends in Events.game_over.

const MASTER_BUS: int = 0
const RAGDOLL_SCRIPT: GDScript = preload("res://game/death/ragdoll.gd")

@export var tuning: DeathTuning
@export var player: Player
@export var player_spawn: Marker3D
## The player's body look, so the ragdoll matches it.
@export var body_tuning: BodyTuning = preload("res://game/player/body_tuning.tres")

var ragdoll: Ragdoll
var _muffle: AudioEffectLowPassFilter
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _grey_tween: Tween

## Seconds until respawn; negative while no death is in progress.
var respawn_time_left: float = -1.0


func _ready() -> void:
	Events.player_caught.connect(_on_player_caught)
	_rng.randomize()
	_muffle = AudioEffectLowPassFilter.new()
	_muffle.cutoff_hz = tuning.muffle_cutoff_hz
	GameState.new_game(tuning.lives_per_game)
	GameState.start_life()


func _process(delta: float) -> void:
	advance(delta)


func is_running() -> bool:
	return respawn_time_left >= 0.0


func advance(delta: float) -> void:
	if not is_running():
		return
	respawn_time_left -= delta
	if respawn_time_left <= 0.0:
		respawn_time_left = -1.0
		if GameState.is_game_over():
			Events.game_over.emit()
		else:
			_respawn()


func _exit_tree() -> void:
	_set_muffled(false)


func _on_player_caught(bot: Node3D, caught: Node3D) -> void:
	if is_running() or caught != player:
		return
	player.die()
	GameState.end_life()
	Events.life_lost.emit(GameState.lives_left)
	respawn_time_left = tuning.respawn_delay
	_spawn_ragdoll(bot)
	_set_grey(true)
	_set_muffled(tuning.muffle_audio)


func _respawn() -> void:
	_clear_ragdoll()
	_set_grey(false)
	_set_muffled(false)
	player.respawn(player_spawn.global_transform, tuning.respawn_grace_time)
	player.get_camera().make_current()
	GameState.start_life()
	Events.player_respawned.emit(player)


## Launch velocity: away from the bot (or backwards if there is none), lifted by fling_lift.
static func fling_velocity(player_position: Vector3, player_forward: Vector3, bot_position: Vector3,
		has_bot: bool, speed: float, lift: float) -> Vector3:
	var away: Vector3 = player_position - bot_position if has_bot else -player_forward
	away.y = 0.0
	if away.length_squared() < 0.0001:
		away = -player_forward
		away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.0 else Vector3.BACK
	return (away + Vector3.UP * lift).normalized() * speed


func _spawn_ragdoll(bot: Node3D) -> void:
	_clear_ragdoll()
	ragdoll = RAGDOLL_SCRIPT.new() as Ragdoll
	ragdoll.name = "Ragdoll"
	ragdoll.tuning = tuning
	ragdoll.body_tuning = body_tuning
	get_parent().add_child(ragdoll)
	var speed: float = _rng.randf_range(tuning.fling_speed_min, tuning.fling_speed_max)
	var forward: Vector3 = -player.global_basis.z
	var velocity: Vector3 = fling_velocity(player.global_position, forward,
			bot.global_position if bot else Vector3.ZERO, bot != null, speed, tuning.fling_lift)
	var spin: Vector3 = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * tuning.fling_spin
	ragdoll.setup(player.global_transform, velocity, spin, player.get_camera().fov)
	ragdoll.camera.make_current()


func _clear_ragdoll() -> void:
	if ragdoll and is_instance_valid(ragdoll):
		ragdoll.queue_free()
	ragdoll = null


## Drains the level's colour (Environment adjustment) or restores it.
func _set_grey(grey: bool) -> void:
	var environment: Environment = _environment()
	if environment == null:
		return
	if _grey_tween and _grey_tween.is_valid():
		_grey_tween.kill()
	environment.adjustment_enabled = true
	if grey:
		_grey_tween = create_tween()
		_grey_tween.tween_property(environment, "adjustment_saturation", 0.0, tuning.grayscale_time)
	else:
		environment.adjustment_saturation = 1.0
		environment.adjustment_enabled = false


func _environment() -> Environment:
	if not is_inside_tree():
		return null
	var world: World3D = get_viewport().world_3d if get_viewport() else null
	if world and world.environment:
		return world.environment
	var node: WorldEnvironment = get_tree().get_first_node_in_group("world_environment") as WorldEnvironment
	return node.environment if node else null


func _set_muffled(on: bool) -> void:
	if _muffle == null:
		return
	var index: int = -1
	for i: int in AudioServer.get_bus_effect_count(MASTER_BUS):
		if AudioServer.get_bus_effect(MASTER_BUS, i) == _muffle:
			index = i
	if on and index < 0:
		AudioServer.add_bus_effect(MASTER_BUS, _muffle)
	elif not on and index >= 0:
		AudioServer.remove_bus_effect(MASTER_BUS, index)
