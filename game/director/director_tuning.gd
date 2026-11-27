class_name DirectorTuning
extends Resource
## Pack spawning and teleport rules for one map.

## Bots spawned per map.
@export var pack_size: int = 3
## Spawn and teleport points must be at least this far from the player, m.
@export var min_spawn_distance: float = 25.0
## On respawn, bots closer than this to the player are moved away out of view, m.
@export var respawn_clear_radius: float = 25.0
## Random navmesh points tried before falling back to spawn markers for an unstuck teleport.
@export var teleport_attempts: int = 30
## Spacing between bots that share one spawn point, m.
@export var clump_spacing: float = 1.2
## Heights above a point checked against the player camera; visible if any is, m.
@export var visibility_probe_heights: PackedFloat32Array = PackedFloat32Array([0.3, 1.1, 2.0])
