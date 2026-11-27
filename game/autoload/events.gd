extends Node
## Signal bus for cross-system events. Emit and connect via the `Events` autoload;
## parents still call children directly, this is only for events that cross systems.

@warning_ignore("unused_signal")
signal player_caught(bot: Node3D, player: Node3D)

@warning_ignore("unused_signal")
signal player_respawned(player: Node3D)

@warning_ignore("unused_signal")
signal nextbot_spawned(bot: Node3D)

## A life was lost on catch; `lives_left` already excludes it (0 = this was the last).
@warning_ignore("unused_signal")
signal life_lost(lives_left: int)

## The last life was lost and the death cam has finished; the game-over screen takes over.
@warning_ignore("unused_signal")
signal game_over
