class_name PlayerTuning
extends Resource
## Every player feel value. Edit player_tuning.tres, not the defaults here.

@export_group("Movement")
## Sprint speed in m/s. Desktop: hold sprint. Mobile (M4): stick past 70%.
@export var run_speed: float = 8.0
## Speed without sprint held, m/s.
@export var walk_speed: float = 5.0
## How fast horizontal velocity reaches the target speed on the ground, m/s².
@export var ground_acceleration: float = 60.0
## Fraction of ground acceleration available in the air (1 = full control).
@export_range(0.0, 1.0) var air_control: float = 0.7
## Downward acceleration on the player, m/s².
@export var gravity: float = 9.8
## Apex of a standing jump, m.
@export var jump_height: float = 1.3
## Grace period after walking off a ledge during which jump still works, s.
@export var coyote_time: float = 0.1
## A jump pressed this long before landing still fires on landing, s.
@export var jump_buffer_time: float = 0.1
## Kept false by design; there is no health. Listed so the rule is visible.
@export var fall_damage: bool = false

@export_group("Look")
## Degrees of rotation per pixel of mouse movement.
@export var mouse_sensitivity: float = 0.12
## Max look up/down, degrees.
@export var pitch_limit: float = 89.0
## Horizontal field of view, degrees.
@export var fov_base: float = 110.0
## Extra FOV at full sprint, degrees; scales in from walk speed to run speed.
@export var fov_sprint_bonus: float = 10.0
## How quickly the FOV follows speed changes, 1/s.
@export var fov_ease_rate: float = 6.0
## Camera roll when turning hard, degrees (M2).
@export var roll_turn_max: float = 15.0
## Camera roll when falling, degrees (M2).
@export var roll_fall_max: float = 25.0

@export_group("Ledge grab (M2)")
## Highest ledge top above head height that can be grabbed, m.
@export var ledge_reach_above_head: float = 0.6
## Duration of the mantle pull-up, s.
@export var mantle_time: float = 0.35

@export_group("Grapple (M2)")
@export var grapple_range: float = 30.0
@export var grapple_pull_speed: float = 18.0
@export var grapple_max_time: float = 2.0
@export var grapple_cooldown: float = 1.5


## Initial upward speed that reaches jump_height under gravity.
func jump_velocity() -> float:
	return sqrt(2.0 * gravity * jump_height)


func air_acceleration() -> float:
	return ground_acceleration * air_control
