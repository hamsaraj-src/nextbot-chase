class_name BodyRig
extends Node3D
## Procedural first-person body built from primitives: jointed arms with fingers (attached to the
## camera) and legs with a pelvis (attached at the player's feet, shown when looking down).
## The Player calls attach_arms() once and animate() every frame; no animation files.
## Every value lives in BodyTuning.

## A foot touched down in the run cycle (twice per cycle, on the ground only).
signal stepped
## Touched down after being airborne; `fall_speed` is the downward speed just before, m/s.
signal landed(fall_speed: float)

const RIGHT: float = 1.0
const LEFT: float = -1.0
const FINGER_COUNT: int = 4
## Share of finger_length taken by the base segment; the tip segment gets the rest.
const FINGER_BASE_SHARE: float = 0.55


## Pivot nodes of one limb. For arms: shoulder, elbow, wrist. For legs: hip, knee, ankle.
class Limb:
	var side: float = RIGHT
	var root: Node3D
	var middle: Node3D
	var end: Node3D
	var finger_joints: Array[Node3D] = []
	var thumb: Node3D


@export var tuning: BodyTuning

var _arms_root: Node3D
var _arms: Array[Limb] = []
var _legs: Array[Limb] = []
var _phase: float = 0.0
var _swing: float = 0.0
var _air: float = 0.0
var _look_sway: Vector2 = Vector2.ZERO
var _land_dip: float = 0.0
var _was_on_floor: bool = true
var _last_air_vertical_speed: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	_build_legs()


## Builds the arms as children of `camera` so they follow the view.
func attach_arms(camera: Node3D) -> void:
	_arms_root = Node3D.new()
	_arms_root.name = "Arms"
	camera.add_child(_arms_root)
	_arms = [_build_arm(RIGHT), _build_arm(LEFT)]


## Poses the body for this frame. `look_delta` is degrees turned since last frame
## (x = yaw to the right, y = pitch up).
func animate(delta: float, horizontal_speed: float, on_floor: bool, vertical_speed: float,
		look_delta: Vector2, alive: bool) -> void:
	visible = alive
	if _arms_root:
		_arms_root.visible = alive
	if not alive or delta <= 0.0:
		return
	_time += delta

	var previous_phase: float = _phase
	_phase = fmod(_phase + TAU * cycle_rate(horizontal_speed, tuning) * delta, TAU)
	if on_floor and _swing >= tuning.step_min_swing and crossed_step(previous_phase, _phase):
		stepped.emit()
	var ground_swing: float = swing_target(horizontal_speed, tuning) if on_floor else 0.0
	_swing = approach(_swing, ground_swing, tuning.swing_blend_rate, delta)
	_air = approach(_air, air_target(on_floor, vertical_speed, tuning), tuning.air_blend_rate, delta)

	if on_floor and not _was_on_floor:
		_land_dip = maxf(_land_dip, land_dip(_last_air_vertical_speed, tuning))
		landed.emit(maxf(-_last_air_vertical_speed, 0.0))
	if not on_floor:
		_last_air_vertical_speed = vertical_speed
	_was_on_floor = on_floor
	_land_dip = approach(_land_dip, 0.0, tuning.land_dip_return_rate, delta)

	_look_sway = sway_step(_look_sway, look_delta, delta, tuning)

	_pose_arms()
	_pose_legs()


# --- Pose maths (static so tests can call them without a scene) ---

## True when the run cycle passed a footfall (phase 0 or PI) between two frames.
static func crossed_step(previous_phase: float, phase: float) -> bool:
	if phase < previous_phase:
		return true  # Wrapped past TAU back to 0.
	return previous_phase < PI and phase >= PI


## Run cycles per second for a given ground speed.
static func cycle_rate(speed: float, t: BodyTuning) -> float:
	if t.stride_length <= 0.0:
		return 0.0
	return minf(maxf(speed, 0.0) / t.stride_length, t.max_cycle_rate)


## 0..1 size of the run swing for a given speed.
static func swing_target(speed: float, t: BodyTuning) -> float:
	if t.full_swing_speed <= 0.0:
		return 1.0
	return clampf(speed / t.full_swing_speed, 0.0, 1.0)


## 0..1 strength of the airborne reach pose. Half on the way up, full when falling fast.
static func air_target(on_floor: bool, vertical_speed: float, t: BodyTuning) -> float:
	if on_floor:
		return 0.0
	var falling: float = maxf(-vertical_speed, 0.0) / maxf(t.full_air_fall_speed, 0.001)
	return clampf(0.5 + 0.5 * falling, 0.0, 1.0)


## (shoulder pitch, elbow bend) in degrees. Arms pump opposite to each other.
static func arm_angles(phase: float, swing: float, air: float, side: float, t: BodyTuning) -> Vector2:
	var s: float = sin(phase) * side
	var shoulder: float = t.shoulder_pitch + s * t.arm_swing * swing + t.air_arm_raise * air
	var elbow: float = t.elbow_bend + (0.5 + 0.5 * s) * t.arm_swing_elbow * swing - t.air_elbow_open * air
	return Vector2(shoulder, maxf(elbow, 0.0))


## (hip pitch, knee bend) in degrees. Each leg moves opposite to the arm on its side; the knee
## folds while the leg swings forward (recovery) and is straight while it pushes back.
static func leg_angles(phase: float, swing: float, air: float, side: float, t: BodyTuning) -> Vector2:
	var s: float = -sin(phase) * side
	var swinging_forward: float = maxf(-cos(phase) * side, 0.0)
	var hip: float = s * t.leg_swing * swing + t.air_leg_tuck * air
	var knee: float = swinging_forward * t.knee_bend * swing + t.air_knee_tuck * air
	return Vector2(hip, knee)


## Landing dip in metres for the vertical speed just before touching down.
static func land_dip(vertical_speed_before_landing: float, t: BodyTuning) -> float:
	return clampf(-vertical_speed_before_landing * t.land_dip_per_speed, 0.0, t.land_dip_max)


## Arms lag behind look turns and settle back. Returns the new (yaw, pitch) sway in degrees.
static func sway_step(sway: Vector2, look_delta: Vector2, delta: float, t: BodyTuning) -> Vector2:
	var pushed: Vector2 = sway + Vector2(look_delta.x, -look_delta.y) * t.look_sway_per_degree
	pushed = pushed.limit_length(t.look_sway_max)
	return pushed.lerp(Vector2.ZERO, 1.0 - exp(-t.look_sway_return_rate * delta))


## Frame-rate independent exponential approach.
static func approach(current: float, target: float, rate: float, delta: float) -> float:
	return lerpf(current, target, 1.0 - exp(-rate * delta))


# --- Posing ---

func _pose_arms() -> void:
	if not _arms_root:
		return
	var bob: float = -tuning.arm_bob * _swing * absf(sin(_phase))
	var breath: float = tuning.breath_amount * sin(TAU * tuning.breath_rate * _time)
	_arms_root.position = Vector3(0.0, bob + breath - _land_dip, 0.0)
	_arms_root.rotation = Vector3(deg_to_rad(_look_sway.y), deg_to_rad(_look_sway.x), 0.0)

	var curl: float = lerpf(tuning.finger_curl, tuning.finger_curl_run, maxf(_swing, _air))
	for arm: Limb in _arms:
		var angles: Vector2 = arm_angles(_phase, _swing, _air, arm.side, tuning)
		arm.root.rotation = Vector3(deg_to_rad(angles.x), deg_to_rad(tuning.shoulder_inward * arm.side), 0.0)
		arm.middle.rotation.x = deg_to_rad(angles.y)
		arm.end.rotation.y = -deg_to_rad(tuning.wrist_twist) * arm.side
		for joint: Node3D in arm.finger_joints:
			joint.rotation.x = -deg_to_rad(curl)
		arm.thumb.rotation.x = -deg_to_rad(curl * 0.5)


func _pose_legs() -> void:
	var dip: Vector3 = Vector3(0.0, -_land_dip, 0.0)
	for leg: Limb in _legs:
		var angles: Vector2 = leg_angles(_phase, _swing, _air, leg.side, tuning)
		leg.root.position = Vector3(tuning.hip_offset.x * leg.side, tuning.hip_offset.y, tuning.hip_offset.z) + dip
		leg.root.rotation.x = deg_to_rad(angles.x)
		leg.middle.rotation.x = -deg_to_rad(angles.y)
		# Keep the foot roughly level with the ground.
		leg.end.rotation.x = -deg_to_rad(angles.x - angles.y)


# --- Building ---

func _build_arm(side: float) -> Limb:
	var sleeve: StandardMaterial3D = _material(tuning.sleeve_color)
	var glove: StandardMaterial3D = _material(tuning.glove_color)
	var skin: StandardMaterial3D = _material(tuning.skin_color)
	var limb: Limb = Limb.new()
	limb.side = side
	limb.root = _pivot(_arms_root, "Shoulder%s" % _side_name(side),
			Vector3(tuning.shoulder_offset.x * side, tuning.shoulder_offset.y, tuning.shoulder_offset.z))
	limb.middle = _segment(limb.root, "UpperArm", tuning.upper_arm_length, tuning.upper_arm_radius, sleeve, false)
	limb.end = _segment(limb.middle, "Forearm", tuning.forearm_length, tuning.forearm_radius, sleeve, false)
	_build_hand(limb, glove, skin)
	return limb


## Palm faces the wrist's local +Z; fingers hang along -Y and curl toward +Z. Fingerless glove:
## palm, thumb and finger bases are gloved, fingertips are bare.
func _build_hand(limb: Limb, glove: StandardMaterial3D, skin: StandardMaterial3D) -> void:
	var palm: MeshInstance3D = MeshInstance3D.new()
	palm.name = "Palm"
	var palm_mesh: BoxMesh = BoxMesh.new()
	palm_mesh.size = tuning.palm_size
	palm.mesh = palm_mesh
	palm.material_override = glove
	palm.position = Vector3(0.0, -tuning.palm_size.y * 0.5, 0.0)
	_no_shadow(palm)
	limb.end.add_child(palm)

	var spacing: float = tuning.palm_size.x / FINGER_COUNT
	for i: int in FINGER_COUNT:
		var x: float = (i - (FINGER_COUNT - 1) * 0.5) * spacing
		# Middle fingers a little longer than index and little finger.
		var length: float = tuning.finger_length * (1.0 if i == 1 or i == 2 else 0.85)
		var knuckle: Node3D = _pivot(limb.end, "Finger%d" % i, Vector3(x, -tuning.palm_size.y, 0.0))
		var tip_joint: Node3D = _segment(knuckle, "Base", length * FINGER_BASE_SHARE, tuning.finger_radius, glove, false)
		_segment(tip_joint, "Tip", length * (1.0 - FINGER_BASE_SHARE), tuning.finger_radius * 0.9, skin, false)
		limb.finger_joints.append(knuckle)
		limb.finger_joints.append(tip_joint)

	# Thumb on the inner edge of the palm (toward the screen centre), angled out and forward.
	var inner_x: float = -limb.side * tuning.palm_size.x * 0.5
	limb.thumb = _pivot(limb.end, "Thumb", Vector3(inner_x, -tuning.palm_size.y * 0.3, tuning.palm_size.z * 0.5))
	limb.thumb.rotation.z = deg_to_rad(35.0) * limb.side
	var thumb_tip: Node3D = _segment(limb.thumb, "Bone", tuning.thumb_length * FINGER_BASE_SHARE,
			tuning.finger_radius * 1.1, glove, false)
	_segment(thumb_tip, "Tip", tuning.thumb_length * (1.0 - FINGER_BASE_SHARE), tuning.finger_radius, skin, false)


func _build_legs() -> void:
	var trousers: StandardMaterial3D = _material(tuning.trousers_color)
	var stripe: StandardMaterial3D = _material(tuning.stripe_color)
	var shoes: StandardMaterial3D = _material(tuning.shoe_color)
	var sole_material: StandardMaterial3D = _material(tuning.sole_color)

	var pelvis: MeshInstance3D = MeshInstance3D.new()
	pelvis.name = "Pelvis"
	var pelvis_mesh: BoxMesh = BoxMesh.new()
	pelvis_mesh.size = tuning.pelvis_size
	pelvis.mesh = pelvis_mesh
	pelvis.material_override = trousers
	pelvis.position = Vector3(0.0, tuning.hip_offset.y + tuning.pelvis_size.y * 0.3, tuning.hip_offset.z)
	add_child(pelvis)

	for side: float in [RIGHT, LEFT]:
		var limb: Limb = Limb.new()
		limb.side = side
		limb.root = _pivot(self, "Hip%s" % _side_name(side),
				Vector3(tuning.hip_offset.x * side, tuning.hip_offset.y, tuning.hip_offset.z))
		limb.middle = _segment(limb.root, "Thigh", tuning.thigh_length, tuning.thigh_radius, trousers, true)
		limb.end = _segment(limb.middle, "Shin", tuning.shin_length, tuning.shin_radius, trousers, true)
		_add_stripe(limb.root, side, tuning.thigh_length, tuning.thigh_radius, stripe)
		_add_stripe(limb.middle, side, tuning.shin_length, tuning.shin_radius, stripe)
		var foot: MeshInstance3D = MeshInstance3D.new()
		foot.name = "Foot"
		var foot_mesh: BoxMesh = BoxMesh.new()
		foot_mesh.size = tuning.foot_size
		foot.mesh = foot_mesh
		foot.material_override = shoes
		# Heel under the ankle, toes pointing forward (-Z).
		foot.position = Vector3(0.0, -tuning.foot_size.y * 0.5, -tuning.foot_size.z * 0.5 + tuning.shin_radius)
		limb.end.add_child(foot)
		var sole: MeshInstance3D = MeshInstance3D.new()
		sole.name = "Sole"
		var sole_mesh: BoxMesh = BoxMesh.new()
		sole_mesh.size = Vector3(tuning.foot_size.x + 0.01, tuning.sole_height, tuning.foot_size.z + 0.01)
		sole.mesh = sole_mesh
		sole.material_override = sole_material
		sole.position = Vector3(0.0, -tuning.foot_size.y * 0.5 - tuning.sole_height * 0.5, 0.0)
		foot.add_child(sole)
		_legs.append(limb)


## Thin stripe down the outer side of a leg segment hanging from `pivot`.
func _add_stripe(pivot: Node3D, side: float, length: float, radius: float, material: StandardMaterial3D) -> void:
	var stripe: MeshInstance3D = MeshInstance3D.new()
	stripe.name = "Stripe"
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(0.004, length, tuning.stripe_width)
	stripe.mesh = mesh
	stripe.material_override = material
	stripe.position = Vector3(side * radius * 0.98, -length * 0.5, 0.0)
	pivot.add_child(stripe)


## Adds a capsule hanging along -Y from `parent` and returns a pivot at its far end.
func _segment(parent: Node3D, segment_name: String, length: float, radius: float,
		material: StandardMaterial3D, casts_shadow: bool) -> Node3D:
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.name = segment_name
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = maxf(length + radius, radius * 2.0)
	capsule.radial_segments = 12
	capsule.rings = 4
	mesh_instance.mesh = capsule
	mesh_instance.material_override = material
	mesh_instance.position = Vector3(0.0, -length * 0.5, 0.0)
	if not casts_shadow:
		_no_shadow(mesh_instance)
	parent.add_child(mesh_instance)
	return _pivot(parent, segment_name + "End", Vector3(0.0, -length, 0.0))


func _pivot(parent: Node3D, pivot_name: String, at: Vector3) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.name = pivot_name
	pivot.position = at
	parent.add_child(pivot)
	return pivot


func _material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	return material


func _no_shadow(mesh_instance: MeshInstance3D) -> void:
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _side_name(side: float) -> String:
	return "R" if side > 0.0 else "L"
