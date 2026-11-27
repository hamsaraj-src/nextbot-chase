class_name Ragdoll
extends Node3D
## Physics body thrown on a catch: pelvis, torso, head, arms and legs as rigid bodies joined by
## cone-twist (shoulders, hips, neck, waist) and hinge (elbows, knees) joints. Dressed like the
## first-person body (black tracksuit, gloves, white sneakers). Carries the death camera.
## Collision layer 4 (ragdoll), hits only the world; continuous collision so a hard fling can't
## tunnel through floors.

const RAGDOLL_LAYER: int = 1 << 3
const WORLD_MASK: int = 1

@export var tuning: DeathTuning
## Colours come from the player's body so the ragdoll matches what you saw in first person.
@export var body_tuning: BodyTuning

var camera: Camera3D
var _bodies: Dictionary[String, RigidBody3D] = {}


## Builds the ragdoll standing at `at` (the player's feet), launches it with `velocity` and
## `spin` (rad/s), and points its camera like the player's.
func setup(at: Transform3D, velocity: Vector3, spin: Vector3, fov: float) -> void:
	global_transform = at
	var dark: StandardMaterial3D = _material(body_tuning.sleeve_color)
	var legs: StandardMaterial3D = _material(body_tuning.trousers_color)
	var skin: StandardMaterial3D = _material(body_tuning.skin_color)
	var glove: StandardMaterial3D = _material(body_tuning.glove_color)
	var shoe: StandardMaterial3D = _material(body_tuning.shoe_color)

	var pelvis: RigidBody3D = _box_part("Pelvis", Vector3(0, 0.95, 0), Vector3(0.32, 0.2, 0.2), 10.0, legs)
	var torso: RigidBody3D = _box_part("Torso", Vector3(0, 1.3, 0), Vector3(0.38, 0.48, 0.22), 15.0, dark)
	var head: RigidBody3D = _sphere_part("Head", Vector3(0, 1.66, 0), 0.12, 4.0, skin)
	_cone("Waist", pelvis, torso, Vector3(0, 1.06, 0), 20.0, 15.0)
	_cone("Neck", torso, head, Vector3(0, 1.54, 0), 35.0, 30.0)

	for side: float in [1.0, -1.0]:
		var tag: String = "R" if side > 0.0 else "L"
		var upper_arm: RigidBody3D = _capsule_part("UpperArm" + tag, Vector3(0.26 * side, 1.35, 0), 0.05, 0.3, 2.0, dark)
		var forearm: RigidBody3D = _capsule_part("Forearm" + tag, Vector3(0.26 * side, 1.07, 0), 0.045, 0.28, 1.5, dark)
		var hand: RigidBody3D = _box_part("Hand" + tag, Vector3(0.26 * side, 0.88, 0), Vector3(0.08, 0.1, 0.04), 0.5, glove)
		_cone("Shoulder" + tag, torso, upper_arm, Vector3(0.24 * side, 1.5, 0), 70.0, 40.0)
		_hinge("Elbow" + tag, upper_arm, forearm, Vector3(0.26 * side, 1.21, 0), 0.0, 140.0)
		_hinge("Wrist" + tag, forearm, hand, Vector3(0.26 * side, 0.93, 0), -40.0, 40.0)

		var thigh: RigidBody3D = _capsule_part("Thigh" + tag, Vector3(0.1 * side, 0.68, 0), 0.075, 0.44, 6.0, legs)
		var shin: RigidBody3D = _capsule_part("Shin" + tag, Vector3(0.1 * side, 0.25, 0), 0.055, 0.42, 4.0, legs)
		var foot: RigidBody3D = _box_part("Foot" + tag, Vector3(0.1 * side, 0.04, -0.07), Vector3(0.1, 0.08, 0.26), 1.0, shoe)
		_cone("Hip" + tag, pelvis, thigh, Vector3(0.1 * side, 0.9, 0), 60.0, 20.0)
		_hinge("Knee" + tag, thigh, shin, Vector3(0.1 * side, 0.46, 0), -140.0, 0.0)
		_hinge("Ankle" + tag, shin, foot, Vector3(0.1 * side, 0.06, 0), -30.0, 30.0)

	for part: RigidBody3D in _bodies.values():
		part.linear_velocity = velocity
		part.angular_velocity = spin
	_add_camera(head, fov)


func body(part: String) -> RigidBody3D:
	return _bodies.get(part) as RigidBody3D


func parts() -> Array[RigidBody3D]:
	var list: Array[RigidBody3D] = []
	list.assign(_bodies.values())
	return list


## Head camera (looks down the body, like lying on the ground in the reference) or a detached
## camera that orbits above the ragdoll (GAME_DESIGN.md §6), per tuning.death_camera_on_head.
func _add_camera(head: RigidBody3D, fov: float) -> void:
	camera = Camera3D.new()
	camera.name = "DeathCamera"
	camera.fov = fov
	camera.near = 0.05
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	if tuning.death_camera_on_head:
		head.add_child(camera)
		camera.position = Vector3(0, 0.04, -0.1)
		camera.rotation_degrees = Vector3(tuning.head_camera_pitch, 0, 0)
	else:
		add_child(camera)
		camera.top_level = true


func _process(_delta: float) -> void:
	if tuning.death_camera_on_head or camera == null:
		return
	var pelvis: RigidBody3D = body("Pelvis")
	var focus: Vector3 = pelvis.global_position
	var away: Vector3 = Vector3(-global_basis.z.x, 0, -global_basis.z.z).normalized() * -tuning.orbit_distance
	camera.global_position = focus + away + Vector3.UP * tuning.orbit_height
	camera.look_at(focus, Vector3.UP)


# --- Building ---

func _new_part(part_name: String, at: Vector3, mass: float) -> RigidBody3D:
	var part: RigidBody3D = RigidBody3D.new()
	part.name = part_name
	part.mass = mass
	part.collision_layer = RAGDOLL_LAYER
	part.collision_mask = WORLD_MASK
	part.continuous_cd = true
	part.linear_damp = tuning.ragdoll_damping
	part.angular_damp = tuning.ragdoll_damping
	part.position = at
	add_child(part)
	_bodies[part_name] = part
	return part


func _box_part(part_name: String, at: Vector3, size: Vector3, mass: float, material: Material) -> RigidBody3D:
	var part: RigidBody3D = _new_part(part_name, at, mass)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	_attach(part, shape, mesh, material)
	return part


func _sphere_part(part_name: String, at: Vector3, radius: float, mass: float, material: Material) -> RigidBody3D:
	var part: RigidBody3D = _new_part(part_name, at, mass)
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = radius
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	_attach(part, shape, mesh, material)
	return part


func _capsule_part(part_name: String, at: Vector3, radius: float, length: float, mass: float,
		material: Material) -> RigidBody3D:
	var part: RigidBody3D = _new_part(part_name, at, mass)
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = radius
	shape.height = length
	var mesh: CapsuleMesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = length
	_attach(part, shape, mesh, material)
	return part


func _attach(part: RigidBody3D, shape: Shape3D, mesh: Mesh, material: Material) -> void:
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	part.add_child(collision)
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	part.add_child(visual)


func _cone(joint_name: String, a: RigidBody3D, b: RigidBody3D, at: Vector3, swing: float, twist: float) -> void:
	var joint: ConeTwistJoint3D = ConeTwistJoint3D.new()
	joint.name = joint_name
	joint.position = at
	add_child(joint)
	joint.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(swing))
	joint.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(twist))
	joint.node_a = joint.get_path_to(a)
	joint.node_b = joint.get_path_to(b)


## Hinge around the body's local X axis (forward/back bending), limited to [lower, upper] degrees.
func _hinge(joint_name: String, a: RigidBody3D, b: RigidBody3D, at: Vector3, lower: float, upper: float) -> void:
	var joint: HingeJoint3D = HingeJoint3D.new()
	joint.name = joint_name
	joint.position = at
	joint.rotation_degrees = Vector3(0, 90, 0)  # Hinge axis is local Z; turn it onto X.
	add_child(joint)
	joint.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
	joint.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(lower))
	joint.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(upper))
	joint.node_a = joint.get_path_to(a)
	joint.node_b = joint.get_path_to(b)


func _material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	return material
