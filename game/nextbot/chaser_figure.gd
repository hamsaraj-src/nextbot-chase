class_name ChaserFigure
extends Node3D
## Procedural 3D chaser creature built from a ChaserLook: a hunched, gaunt humanoid with jointed
## long legs (or a ragged floating trail), long arms ending in clawed fingers, and a creepy face
## (dark sockets with glowing pupils; a toothy grin, a gaping jaw or a slit). While chasing it
## strides, leans in, claps in front of its chest, twitches its head and works its jaw.
## Faces -Z. The Nextbot calls animate() every frame and turns the figure to face you.

## Hands met (once per clap). The Nextbot plays the clap sound.
signal clapped

var look: ChaserLook

var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _jaw: Node3D
var _legs: Array[Dictionary] = []  # {hip, knee, ankle, side}
var _arms: Array[Dictionary] = []  # {shoulder, elbow, side, fingers}
var _walk_phase: float = 0.0
var _clap_phase: float = 0.0
var _time: float = 0.0
var _twitch_left: float = 0.0
var _twitch_hold_left: float = 0.0
var _twitch_target: Vector3 = Vector3.ZERO
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _materials: Dictionary[String, StandardMaterial3D] = {}


func build(chaser_look: ChaserLook) -> void:
	look = chaser_look
	_rng.randomize()
	_twitch_left = _rng.randf_range(look.twitch_interval.x, look.twitch_interval.y)
	_hips = _pivot(self, Vector3(0, look.hip_height(), 0))
	if look.floats:
		_build_trail()
	else:
		for side: float in [1.0, -1.0]:
			_build_leg(side)
	_torso = _pivot(_hips, Vector3.ZERO)
	_build_torso()
	for side: float in [1.0, -1.0]:
		_build_arm(side)
	_build_head()


func _build_leg(side: float) -> void:
	var hip: Node3D = _pivot(self, Vector3(side * look.hip_width, look.hip_height(), 0))
	_limb(hip, look.thigh_length, look.leg_radius, look.legs_colour)
	var knee: Node3D = _pivot(hip, Vector3(0, -look.thigh_length, 0))
	_limb(knee, look.shin_length, look.leg_radius * 0.85, look.legs_colour)
	var ankle: Node3D = _pivot(knee, Vector3(0, -look.shin_length, 0))
	_box(ankle, Vector3(0, -0.02, -look.foot_length * 0.35), Vector3(0.07, 0.04, look.foot_length), look.skin_shadow)
	_legs.append({"hip": hip, "knee": knee, "ankle": ankle, "side": side})


func _build_trail() -> void:
	var trail: CylinderMesh = CylinderMesh.new()
	trail.top_radius = look.trail_width * 0.5
	trail.bottom_radius = 0.02
	trail.height = look.trail_length
	trail.radial_segments = 7  # Few sides: a ragged, faceted look.
	_mesh(_hips, trail, Vector3(0, -look.trail_length * 0.5, 0), look.legs_colour, "trail")


func _build_torso() -> void:
	var chest: Vector3 = look.chest_size
	_ellipsoid(_torso, Vector3(0, look.torso_length * 0.35, 0), Vector3(chest.x * 0.6, look.torso_length * 0.7, chest.z * 0.7), look.torso_colour)
	_ellipsoid(_torso, Vector3(0, look.torso_length * 0.78, 0), chest, look.torso_colour)
	if look.ribs:
		for i: int in 4:
			var y: float = look.torso_length * (0.62 + i * 0.07)
			_box(_torso, Vector3(0, y, -chest.z * 0.46), Vector3(chest.x * (0.8 - i * 0.08), 0.012, 0.02), look.skin_shadow)


func _build_arm(side: float) -> void:
	var shoulder: Node3D = _pivot(_torso, Vector3(side * look.shoulder_width, look.torso_length * 0.9, 0))
	_ellipsoid(shoulder, Vector3.ZERO, Vector3.ONE * look.arm_radius * 2.6, look.skin_shadow)
	_limb(shoulder, look.upper_arm_length, look.arm_radius, look.skin)
	var elbow: Node3D = _pivot(shoulder, Vector3(0, -look.upper_arm_length, 0))
	_ellipsoid(elbow, Vector3.ZERO, Vector3.ONE * look.arm_radius * 2.3, look.skin_shadow)
	_limb(elbow, look.forearm_length, look.arm_radius * 0.85, look.skin)
	var wrist: Node3D = _pivot(elbow, Vector3(0, -look.forearm_length, 0))
	_box(wrist, Vector3(0, -look.hand_size.y * 0.5, 0), look.hand_size, look.skin)
	var fingers: Array[Node3D] = []
	for i: int in look.finger_count:
		var x: float = (i - (look.finger_count - 1) * 0.5) * (look.hand_size.x / maxf(look.finger_count, 1))
		var knuckle: Node3D = _pivot(wrist, Vector3(x, -look.hand_size.y, 0))
		_limb(knuckle, look.finger_length * 0.75, look.finger_radius, look.skin)
		var claw: Node3D = _pivot(knuckle, Vector3(0, -look.finger_length * 0.75, 0))
		claw.rotation.x = deg_to_rad(-25.0)
		_limb(claw, look.finger_length * 0.3, look.finger_radius * 0.7, look.claws)
		fingers.append(knuckle)
	_arms.append({"shoulder": shoulder, "elbow": elbow, "side": side, "fingers": fingers})


func _build_head() -> void:
	var neck: Node3D = _pivot(_torso, Vector3(0, look.torso_length, 0))
	neck.rotation.x = deg_to_rad(look.hunch * 0.6)  # Crane the neck forward out of the hunch.
	_limb_up(neck, look.neck_length, look.arm_radius * 1.3, look.skin)
	_head = _pivot(neck, Vector3(0, look.neck_length + look.head_size.y * 0.42, -look.head_forward))
	var size: Vector3 = look.head_size
	_ellipsoid(_head, Vector3.ZERO, size, look.skin)
	# Gaunt cheeks: darker hollows under the eyes.
	for s: float in [1.0, -1.0]:
		_ellipsoid(_head, Vector3(s * size.x * 0.3, -size.y * 0.08, -size.z * 0.4), Vector3(0.05, 0.08, 0.03), look.skin_shadow)
	_build_eyes(size)
	_build_mouth(size)


func _build_eyes(size: Vector3) -> void:
	if look.eye_count == 0:
		return
	var xs: Array[float] = [0.0]
	if look.eye_count == 2:
		xs = [-look.eye_spacing, look.eye_spacing]
	var front: float = -size.z * 0.45
	for x: float in xs:
		var at: Vector3 = Vector3(x, size.y * 0.12, front)
		var r: float = look.eye_socket_radius
		_ellipsoid(_head, at, Vector3(r * 2.0, r * 2.3, r * 1.2), look.socket)
		var pupil: float = r * look.pupil_scale * 2.0
		_ellipsoid(_head, at + Vector3(0, 0, -r * 0.55), Vector3.ONE * pupil, look.pupil_glow, "glow")


func _build_mouth(size: Vector3) -> void:
	var width: float = size.x * look.mouth_width
	var y: float = -size.y * 0.25
	var front: float = -size.z * 0.44
	match look.mouth:
		ChaserLook.Mouth.SLIT:
			_box(_head, Vector3(0, y, front), Vector3(width * 0.6, 0.008, 0.02), look.mouth_inside)
		ChaserLook.Mouth.GRIN:
			_box(_head, Vector3(0, y, front), Vector3(width, look.mouth_height, 0.03), look.mouth_inside)
			# Corners curl up into the cheeks.
			for s: float in [1.0, -1.0]:
				var corner: MeshInstance3D = _box(_head, Vector3(s * width * 0.5, y + look.mouth_height * 0.5, front + 0.005),
						Vector3(width * 0.18, look.mouth_height * 0.5, 0.03), look.mouth_inside)
				corner.rotation_degrees.z = 35.0 * s
			_teeth(_head, Vector3(0, y + look.mouth_height * 0.28, front - 0.012), width, true)
			_teeth(_head, Vector3(0, y - look.mouth_height * 0.28, front - 0.012), width, false)
		ChaserLook.Mouth.GAPE:
			_box(_head, Vector3(0, y, front + 0.01), Vector3(width, look.mouth_height, 0.03), look.mouth_inside)
			_teeth(_head, Vector3(0, y + look.mouth_height * 0.4, front - 0.01), width, true)
			_jaw = _pivot(_head, Vector3(0, y, -size.z * 0.2))
			_box(_jaw, Vector3(0, -look.mouth_height * 0.6, -size.z * 0.24), Vector3(width * 1.05, look.mouth_height * 0.6, size.z * 0.12), look.skin)
			_box(_jaw, Vector3(0, -look.mouth_height * 0.25, -size.z * 0.2), Vector3(width * 0.95, look.mouth_height * 0.3, size.z * 0.1), look.mouth_inside)
			_teeth(_jaw, Vector3(0, -look.mouth_height * 0.1, -size.z * 0.27), width * 0.95, false)


## A row of pointed teeth across `width`, pointing down (upper row) or up (lower row).
func _teeth(parent: Node3D, centre: Vector3, width: float, upper: bool) -> void:
	if look.teeth_count == 0:
		return
	var count: int = look.teeth_count if upper else maxi(look.teeth_count - 2, 1)
	var tooth_width: float = width / count
	for i: int in count:
		var tooth: PrismMesh = PrismMesh.new()
		tooth.size = Vector3(tooth_width * 0.85, look.mouth_height * 0.55, 0.012)
		var at: Vector3 = centre + Vector3((i - (count - 1) * 0.5) * tooth_width, 0, 0)
		var instance: MeshInstance3D = _mesh(parent, tooth, at, look.teeth, "teeth")
		if upper:
			instance.rotation_degrees.z = 180.0


# --- Animation ---

## Poses the creature for `speed` m/s: stride, lean, clap, head twitch and jaw.
func animate(delta: float, speed: float) -> void:
	_time += delta
	var moving: float = clampf(speed / 3.0, 0.0, 1.0)
	_walk_phase = fmod(_walk_phase + TAU * speed / maxf(look.stride_length, 0.1) * delta, TAU)
	var previous_clap: float = _clap_phase
	_clap_phase = fmod(_clap_phase + TAU * look.clap_rate * delta, TAU)
	if clap_crossed(previous_clap, _clap_phase):
		clapped.emit()

	for leg: Dictionary in _legs:
		var side: float = leg["side"]
		var swing: float = sin(_walk_phase) * side
		var forward: float = maxf(cos(_walk_phase) * side, 0.0)
		var hip_angle: float = look.leg_swing * moving * swing
		var knee_angle: float = look.knee_bend + look.knee_swing * moving * forward
		(leg["hip"] as Node3D).rotation.x = deg_to_rad(hip_angle)
		(leg["knee"] as Node3D).rotation.x = -deg_to_rad(knee_angle)
		(leg["ankle"] as Node3D).rotation.x = -deg_to_rad(hip_angle - knee_angle)

	var bob: float
	if look.floats:
		bob = look.float_bob * sin(TAU * look.float_bob_rate * _time)
	else:
		bob = look.bounce * moving * absf(sin(_walk_phase)) - look.bounce * 0.5
	_hips.position.y = look.hip_height() + bob
	_torso.rotation.x = -deg_to_rad(look.hunch + look.lean * moving)
	_torso.rotation.z = deg_to_rad(4.0 * moving * sin(_walk_phase))

	_pose_arms()
	_update_twitch(delta)
	if _jaw:
		var chomp: float = 0.5 + 0.5 * sin(TAU * look.jaw_rate * _time + sin(_time * 3.1))
		_jaw.rotation.x = deg_to_rad(look.jaw_open * chomp)


func _pose_arms() -> void:
	# Arms hang from the hunched torso; add the hunch back so the clap stays in front of the chest.
	var raise: float = deg_to_rad(look.clap_raise) - _torso.rotation.x
	var closed_yaw: float = clap_closed_yaw(look)
	var openness: float = clap_openness(_clap_phase)
	for arm: Dictionary in _arms:
		var side: float = arm["side"]
		(arm["shoulder"] as Node3D).rotation = Vector3(raise, side * (closed_yaw - deg_to_rad(look.clap_open) * openness), 0.0)
		(arm["elbow"] as Node3D).rotation.x = deg_to_rad(look.elbow_bend * (0.4 + 0.6 * openness))
		for finger: Node3D in arm["fingers"]:
			finger.rotation.x = deg_to_rad(10.0 + 30.0 * openness)


## Every few seconds the head snaps to a random tilt, holds, then settles.
func _update_twitch(delta: float) -> void:
	_twitch_left -= delta
	if _twitch_left <= 0.0:
		_twitch_left = _rng.randf_range(look.twitch_interval.x, look.twitch_interval.y)
		_twitch_hold_left = look.twitch_hold
		var a: float = deg_to_rad(look.twitch_angle)
		_twitch_target = Vector3(_rng.randf_range(-a, a) * 0.4, _rng.randf_range(-a, a) * 0.6, _rng.randf_range(-a, a))
	var target: Vector3 = _twitch_target if _twitch_hold_left > 0.0 else Vector3.ZERO
	_twitch_hold_left = maxf(_twitch_hold_left - delta, 0.0)
	# Snap in fast, settle back slowly.
	var rate: float = 40.0 if _twitch_hold_left > 0.0 else 4.0
	_head.rotation = _head.rotation.lerp(target, 1.0 - exp(-rate * delta))


## 0 when the hands meet, 1 when the arms are fully open. Hands meet at phase 0 (and TAU).
static func clap_openness(phase: float) -> float:
	return 0.5 - 0.5 * cos(phase)


## True when the clap cycle wrapped past TAU (the hands just met).
static func clap_crossed(previous_phase: float, phase: float) -> bool:
	return phase < previous_phase


## Inward turn (radians) that brings the hands together in front of the chest.
static func clap_closed_yaw(chaser: ChaserLook) -> float:
	var reach: float = chaser.arm_reach() * sin(deg_to_rad(chaser.clap_raise))
	return asin(clampf(chaser.shoulder_width / maxf(reach, 0.01), 0.0, 1.0))


# --- Building helpers ---

func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.position = at
	parent.add_child(pivot)
	return pivot


## Capsule hanging down from `parent` (along -Y), `length` long.
func _limb(parent: Node3D, length: float, radius: float, colour: Color) -> MeshInstance3D:
	var mesh: CapsuleMesh = CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(length + radius, radius * 2.0)
	mesh.radial_segments = 10
	mesh.rings = 3
	return _mesh(parent, mesh, Vector3(0, -length * 0.5, 0), colour)


## Capsule rising up from `parent` (along +Y), `length` long.
func _limb_up(parent: Node3D, length: float, radius: float, colour: Color) -> MeshInstance3D:
	var instance: MeshInstance3D = _limb(parent, length, radius, colour)
	instance.position.y = length * 0.5
	return instance


func _ellipsoid(parent: Node3D, at: Vector3, size: Vector3, colour: Color, kind: String = "") -> MeshInstance3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 16
	mesh.rings = 10
	var instance: MeshInstance3D = _mesh(parent, mesh, at, colour, kind)
	instance.scale = size
	return instance


func _box(parent: Node3D, at: Vector3, size: Vector3, colour: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, at, colour)


## `kind` "glow" = unshaded (pupils), "teeth" = slightly glossy, "trail" = double-sided cloth.
func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, colour: Color, kind: String = "") -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.layers = 2  # Outside the floor shadow decal's cull mask.
	var key: String = "%s/%s" % [colour.to_html(), kind]
	if not _materials.has(key):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = colour
		material.roughness = 0.65
		if kind == "glow":
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		elif kind == "teeth":
			material.roughness = 0.35
		elif kind == "trail":
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[key] = material
	instance.material_override = _materials[key]
	parent.add_child(instance)
	return instance
