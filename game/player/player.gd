class_name Player
extends CharacterBody3D
## First-person runner: mouse look, walk/sprint, jump with coyote time, strong air control,
## no fall damage. Ledge grab, crouch, grapple and the camera rig arrive in M2.

@export var tuning: PlayerTuning

var is_alive: bool = true

var _spawn_grace_left: float = 0.0
var _pitch_degrees: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _alive_collision_layer: int = 0

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera


func _ready() -> void:
	_alive_collision_layer = collision_layer
	_camera.fov = tuning.fov_base
	_capture_mouse()


func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(motion.relative)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed():
		_capture_mouse()


func _physics_process(delta: float) -> void:
	_spawn_grace_left = maxf(_spawn_grace_left - delta, 0.0)
	if not is_alive:
		return

	var input: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish_direction: Vector3 = global_transform.basis * Vector3(input.x, 0.0, input.y)
	var max_speed: float = tuning.run_speed if Input.is_action_pressed("sprint") else tuning.walk_speed
	var on_floor: bool = is_on_floor()
	var acceleration: float = tuning.ground_acceleration if on_floor else tuning.air_acceleration()

	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	horizontal = accelerate_horizontal(horizontal, wish_direction, max_speed, acceleration, delta, on_floor)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	_coyote_timer = tuning.coyote_time if on_floor else _coyote_timer - delta
	_jump_buffer_timer = tuning.jump_buffer_time if Input.is_action_just_pressed("jump") else _jump_buffer_timer - delta
	if not on_floor:
		velocity.y -= tuning.gravity * delta
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = tuning.jump_velocity()
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0

	move_and_slide()


## Moves horizontal velocity toward wish_direction * max_speed. In the air with no input,
## momentum is kept (drops and jumps carry speed).
static func accelerate_horizontal(current: Vector3, wish_direction: Vector3, max_speed: float,
		acceleration: float, delta: float, on_floor: bool) -> Vector3:
	if not on_floor and wish_direction.is_zero_approx():
		return current
	return current.move_toward(wish_direction * max_speed, acceleration * delta)


## Called by the death sequence on catch: freeze and stop being touchable.
func die() -> void:
	is_alive = false
	velocity = Vector3.ZERO
	collision_layer = 0


## Called by the death sequence after the respawn delay. Can't be caught for `grace` seconds.
func respawn(at: Transform3D, grace: float = 0.0) -> void:
	global_transform = at
	velocity = Vector3.ZERO
	_pitch_degrees = 0.0
	_head.rotation = Vector3.ZERO
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	collision_layer = _alive_collision_layer
	_spawn_grace_left = grace
	is_alive = true


func is_catchable() -> bool:
	return is_alive and _spawn_grace_left <= 0.0


func get_camera() -> Camera3D:
	return _camera


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func _look(relative: Vector2) -> void:
	if not is_alive:
		return
	rotate_y(deg_to_rad(-relative.x * tuning.mouse_sensitivity))
	_pitch_degrees = clampf(_pitch_degrees - relative.y * tuning.mouse_sensitivity,
			-tuning.pitch_limit, tuning.pitch_limit)
	_head.rotation.x = deg_to_rad(_pitch_degrees)


func _capture_mouse() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
