class_name DeathSequence
extends Node
## Catch → respawn. M1: freeze the player, wait respawn_delay, teleport to PlayerSpawn.
## Each game has tuning.lives_per_game lives; after the last one the delay ends in
## Events.game_over instead of a respawn. M2 adds the ragdoll fling, grayscale and detached death camera (GAME_DESIGN.md §6).

@export var tuning: DeathTuning
@export var player: Player
@export var player_spawn: Marker3D

## Seconds until respawn; negative while no death is in progress.
var respawn_time_left: float = -1.0


func _ready() -> void:
	Events.player_caught.connect(_on_player_caught)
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


func _on_player_caught(_bot: Node3D, caught: Node3D) -> void:
	if is_running() or caught != player:
		return
	player.die()
	GameState.end_life()
	Events.life_lost.emit(GameState.lives_left)
	respawn_time_left = tuning.respawn_delay


func _respawn() -> void:
	player.respawn(player_spawn.global_transform, tuning.respawn_grace_time)
	GameState.start_life()
	Events.player_respawned.emit(player)
