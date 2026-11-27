class_name Nextbot
extends CharacterBody3D
## A flat, always-facing-you chaser. Feeds NextbotBrain each tick, paths with NavigationAgent3D
## and catches the player on contact. The director spawns it and handles unstuck teleports.

## Emitted when the brain gives up on the current spot; the director teleports the bot.
signal unstuck_requested(bot: Nextbot)

const MIN_STEER_DISTANCE: float = 0.05
const EYE_HEIGHT_FRACTION: float = 0.8
const SILENT_AUDIO_DRIVER: String = "Dummy"
const SILENT_DB: float = -80.0

@export var data: NextbotData

## Set by the director before the bot enters the tree.
var target: Player
var brain: NextbotBrain

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var _sprite: Sprite3D = $Sprite
@onready var _agent: NavigationAgent3D = $Agent
@onready var _kill_zone: Area3D = $KillZone
@onready var _kill_shape: CollisionShape3D = $KillZone/Shape
@onready var _voice: AudioStreamPlayer3D = $Voice
@onready var _shadow: Decal = $Shadow

var _figure: ChaserFigure
var _clap: AudioStreamPlayer3D


func _ready() -> void:
	brain = NextbotBrain.new(data)
	brain.state_changed.connect(_on_brain_state_changed)
	_apply_data()


## Voice volume follows the distance to whoever is listening (the active camera).
func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var gain: float = voice_gain(_voice.global_position.distance_to(camera.global_position),
			data.sound_full_distance, data.sound_max_distance)
	_voice.volume_db = data.sound_volume_db + linear_to_db(gain) if gain > 0.0 else SILENT_DB
	if _figure:
		_clap.volume_db = data.clap_volume_db + linear_to_db(gain) if gain > 0.0 else SILENT_DB
		_figure.animate(delta, Vector2(velocity.x, velocity.z).length())
		_face(camera.global_position, delta)


## 0..1 loudness for a listener `distance` m away: 1 up to `full`, 0 from `max_distance`, and an
## eased (quadratic) fade in between, so a bot gets loud quickly as it closes in.
static func voice_gain(distance: float, full: float, max_distance: float) -> float:
	if distance <= full:
		return 1.0
	if distance >= max_distance or max_distance <= full:
		return 0.0
	var t: float = (distance - full) / (max_distance - full)
	return (1.0 - t) * (1.0 - t)


func _physics_process(delta: float) -> void:
	var has_target: bool = target != null
	var target_position: Vector3 = target.global_position if has_target else global_position
	var target_alive: bool = has_target and target.is_alive
	var sees_target: bool = has_target and (not data.can_lose_target or _can_see(target_position))
	var wants_to_move: bool = target_alive and global_position.distance_to(target_position) > data.kill_radius

	brain.update(delta, global_position, wants_to_move, sees_target, target_position)
	if brain.consume_repath() and has_target:
		_agent.target_position = (brain.last_seen_position
				if brain.state == NextbotBrain.State.SEARCH else target_position)

	_try_catch()
	_move(delta)


## Instantly place the bot (unstuck teleport) and resume the chase.
func teleport_to(point: Vector3) -> void:
	global_position = point
	velocity = Vector3.ZERO
	brain.finish_unstuck()


func distance_to_target() -> float:
	return global_position.distance_to(target.global_position) if target else INF


func _apply_data() -> void:
	_sprite.texture = data.face
	_sprite.modulate = data.tint
	_sprite.pixel_size = data.height / float(data.face.get_height())
	_sprite.position.y = data.height * 0.5

	# Soft contact shadow on the floor (the sprite is on layer 2, outside the decal's cull mask).
	_shadow.size = Vector3(data.shadow_size, _shadow.size.y, data.shadow_size)
	if data.figure:
		_build_figure()

	var kill_sphere: SphereShape3D = SphereShape3D.new()
	kill_sphere.radius = data.kill_radius
	_kill_shape.shape = kill_sphere

	_voice.stream = data.sound
	_voice.pitch_scale = data.sound_pitch
	# Distance volume is set every frame by _process (voice_gain); the player node keeps 3D
	# panning and the high-frequency roll-off with distance, so far bots sound muffled.
	_voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	_voice.max_distance = 0.0
	_voice.volume_db = SILENT_DB
	# Headless runs (tests, smoke) use the silent Dummy driver; a looping 3D playback still
	# running when they quit is reported as a leaked AudioStreamWAV (Godot 4.7.2).
	if data.sound and AudioServer.get_driver_name() != SILENT_AUDIO_DRIVER:
		_voice.play()


func _build_figure() -> void:
	_sprite.visible = false
	_figure = ChaserFigure.new()
	_figure.name = "Figure"
	add_child(_figure)
	_figure.build(data.figure)
	_clap = AudioStreamPlayer3D.new()
	_clap.name = "Clap"
	_clap.bus = &"SFX"
	_clap.stream = data.clap_sound
	_clap.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	_clap.max_distance = 0.0
	_clap.volume_db = SILENT_DB
	_clap.position = Vector3(0, data.height * 0.6, 0)
	add_child(_clap)
	_figure.clapped.connect(_on_figure_clapped)


func _on_figure_clapped() -> void:
	if data.clap_sound and AudioServer.get_driver_name() != SILENT_AUDIO_DRIVER:
		_clap.play()


## Turns the 3D figure (yaw only) toward `point`.
func _face(point: Vector3, delta: float) -> void:
	var to_point: Vector3 = point - _figure.global_position
	to_point.y = 0.0
	if to_point.length_squared() < 0.01:
		return
	var target_yaw: float = atan2(-to_point.x, -to_point.z)
	_figure.rotation.y = lerp_angle(_figure.rotation.y, target_yaw, 1.0 - exp(-data.figure_turn_rate * delta))


func _move(delta: float) -> void:
	if not is_on_floor():
		# Commit to drops: keep the take-off momentum instead of re-steering mid-air, or a bot that
		# repaths while falling can swerve back onto the ledge below and get stuck there.
		velocity.y -= _gravity * delta
		move_and_slide()
		return
	var horizontal: Vector3 = Vector3.ZERO
	if brain.state != NextbotBrain.State.UNSTUCK and not _agent.is_navigation_finished():
		var to_next: Vector3 = _agent.get_next_path_position() - global_position
		to_next.y = 0.0
		var distance: float = to_next.length()
		if distance > MIN_STEER_DISTANCE:
			# Never overshoot a waypoint in one step, or the bot jitters around it.
			horizontal = to_next / distance * minf(data.speed, distance / delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = 0.0
	move_and_slide()


func _try_catch() -> void:
	for body: Node3D in _kill_zone.get_overlapping_bodies():
		var player: Player = body as Player
		if player and player.is_catchable() and brain.on_contact():
			Events.player_caught.emit(self, player)
			return


func _can_see(target_position: Vector3) -> bool:
	var eye_offset: Vector3 = Vector3.UP * data.height * EYE_HEIGHT_FRACTION
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			global_position + eye_offset, target_position + eye_offset, PhysicsLayers.WORLD)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _on_brain_state_changed(_from: NextbotBrain.State, to: NextbotBrain.State) -> void:
	if to == NextbotBrain.State.UNSTUCK:
		unstuck_requested.emit(self)
