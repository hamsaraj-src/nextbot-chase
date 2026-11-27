class_name DeathTuning
extends Resource
## Death sequence timing. M1 only respawns; M2 adds fling, grayscale and death camera values.

## Seconds from catch to respawn.
@export var respawn_delay: float = 2.2
## Seconds after respawning during which the player can't be caught.
@export var respawn_grace_time: float = 1.0
