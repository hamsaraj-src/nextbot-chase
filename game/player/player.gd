class_name Player
extends CharacterBody3D
## First-person runner: mouse look, walk/sprint, jump with coyote time, strong air control,
## no fall damage. Procedural arms and legs via BodyRig; footsteps and breathing via PlayerAudio.
## Ledge grab, crouch, grapple and the camera rig arrive in M2.

@export var tuning: PlayerTuning

var is_alive: bool = true

var _spawn_grace_left: float = 0.0
var _pitch_degrees: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _alive_collision_layer: int = 0
## Degrees turned since the last rendered frame (x = yaw right, y = pitch up), for arm sway.
var _look_delta: Vector2 = Vector2.ZERO
## From the player's settings (SettingsData): multiplier on tuning.mouse_sensitivity, and 1 or -1.
var _sensitivity_scale: float = 1.0
var _pitch_sign: float = 1.0
## FOV before the sprint bonus: from the player's settings, else tuning.fov_base.
var _base_fov: float = 0.0

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera
@onready var _body: BodyRig = $BodyRig
@onready var _audio: PlayerAudio = $Audio


func _ready() -> void:
	_alive_collision_layer = collision_layer
	_base_fov = tuning.fov_base
	_camera.fov = _base_fov
	_body.attach_arms(_camera)
	_body.stepped.connect(_on_body_stepped)
	_body.landed.connect(_audio.play_land)
	# Looked up by path: the graybox builder compiles this script where autoloads don't exist.
	var settings: Node = get_node_or_null("/root/Settings")
	if settings:
		apply_settings(settings.get("data") as SettingsData)
	_capture_mouse()


func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(motion.relative)
	elif event is InputEventMouseButton and event.is_pressed():
		_capture_mouse()


func _process(delta: float) -> void:
	_body.animate(delta, horizontal_speed(), is_on_floor(), velocity.y, _look_delta, is_alive)
	_look_delta = Vector2.ZERO
	_audio.update(delta, horizontal_speed() / tuning.run_speed, is_alive)
	var target_fov: float = sprint_fov(_base_fov, tuning.fov_sprint_bonus, horizontal_speed(),
			tuning.walk_speed, tuning.run_speed)
	_camera.fov = lerpf(_camera.fov, target_fov, 1.0 - exp(-tuning.fov_ease_rate * delta))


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


## Base FOV plus a bonus that grows from 0 at walk speed to the full bonus at run speed.
static func sprint_fov(base: float, bonus: float, speed: float, walk_speed: float, run_speed: float) -> float:
	if run_speed <= walk_speed:
		return base
	return base + bonus * clampf((speed - walk_speed) / (run_speed - walk_speed), 0.0, 1.0)


func _on_body_stepped() -> void:
	_audio.play_step(horizontal_speed() / tuning.run_speed)


## Called by the Settings autoload (via the "player" group) whenever options change.
func apply_settings(settings: SettingsData) -> void:
	# Before _ready the camera doesn't exist yet; _ready applies the settings itself.
	if settings == null or not is_node_ready():
		return
	_sensitivity_scale = settings.mouse_sensitivity
	_pitch_sign = -1.0 if settings.invert_y else 1.0
	_base_fov = settings.fov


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
	var sensitivity: float = tuning.mouse_sensitivity * _sensitivity_scale
	rotate_y(deg_to_rad(-relative.x * sensitivity))
	var previous_pitch: float = _pitch_degrees
	_pitch_degrees = clampf(_pitch_degrees - relative.y * sensitivity * _pitch_sign,
			-tuning.pitch_limit, tuning.pitch_limit)
	_look_delta += Vector2(relative.x * sensitivity, _pitch_degrees - previous_pitch)
	_head.rotation.x = deg_to_rad(_pitch_degrees)


func _capture_mouse() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
