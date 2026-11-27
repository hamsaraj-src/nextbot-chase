class_name DeathSequence
extends Node
## Catch → respawn. M1: freeze the player, wait respawn_delay, teleport to PlayerSpawn.
## M2 adds the ragdoll fling, grayscale and detached death camera (GAME_DESIGN.md §6).

@export var tuning: DeathTuning
@export var player: Player
@export var player_spawn: Marker3D

## Seconds until respawn; negative while no death is in progress.
var respawn_time_left: float = -1.0


func _ready() -> void:
	Events.player_caught.connect(_on_player_caught)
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
		_respawn()


func _on_player_caught(_bot: Node3D, caught: Node3D) -> void:
	if is_running() or caught != player:
		return
	player.die()
	GameState.end_life()
	respawn_time_left = tuning.respawn_delay


func _respawn() -> void:
	player.respawn(player_spawn.global_transform, tuning.respawn_grace_time)
	GameState.start_life()
	Events.player_respawned.emit(player)
