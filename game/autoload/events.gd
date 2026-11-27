extends Node
## Signal bus for cross-system events. Emit and connect via the `Events` autoload;
## parents still call children directly, this is only for events that cross systems.

@warning_ignore("unused_signal")
signal player_caught(bot: Node3D, player: Node3D)

@warning_ignore("unused_signal")
signal player_respawned(player: Node3D)

@warning_ignore("unused_signal")
signal nextbot_spawned(bot: Node3D)
