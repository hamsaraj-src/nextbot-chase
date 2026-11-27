class_name BodyTuning
extends Resource
## Procedural first-person body: arm and leg proportions, run cycle, jump/fall reach, look sway,
## landing dip. Edit body_tuning.tres, not the defaults here. Angles in degrees, lengths in metres.

@export_group("Arms: shape")
## Shoulder position relative to the camera (x = sideways for the right arm, mirrored for left).
@export var shoulder_offset: Vector3 = Vector3(0.2, -0.2, 0.06)
@export var upper_arm_length: float = 0.27
@export var forearm_length: float = 0.25
@export var upper_arm_radius: float = 0.048
@export var forearm_radius: float = 0.04
@export var palm_size: Vector3 = Vector3(0.085, 0.1, 0.03)
@export var finger_length: float = 0.075
@export var finger_radius: float = 0.0095
@export var thumb_length: float = 0.06

@export_group("Arms: rest pose")
## Upper arm pitch forward from hanging straight down.
@export var shoulder_pitch: float = 55.0
## Upper arm turned inward toward the screen centre.
@export var shoulder_inward: float = 12.0
## Extra elbow bend on top of the upper arm.
@export var elbow_bend: float = 60.0
## Wrist twist so palms face inward like a runner's hands (0 = palms down).
@export var wrist_twist: float = 70.0
## Finger curl per joint at rest (0 = flat hand).
@export var finger_curl: float = 25.0
## Finger curl per joint at full sprint (loose fist).
@export var finger_curl_run: float = 55.0

@export_group("Legs: shape")
## Hip joint relative to the player's feet (x = sideways for the right leg, mirrored for left).
## Positive z puts the legs a little behind the camera so they show when looking down.
@export var hip_offset: Vector3 = Vector3(0.11, 0.93, 0.06)
@export var thigh_length: float = 0.45
@export var shin_length: float = 0.43
@export var thigh_radius: float = 0.075
@export var shin_radius: float = 0.055
@export var foot_size: Vector3 = Vector3(0.1, 0.07, 0.26)
@export var pelvis_size: Vector3 = Vector3(0.32, 0.14, 0.14)

@export_group("Run cycle")
## Ground covered by one full cycle (two steps), m. Cycle rate = speed / stride_length.
@export var stride_length: float = 2.6
## Cap on cycles per second, so very high speeds stay readable.
@export var max_cycle_rate: float = 2.6
## Speed at which the swing reaches full size, m/s. Below it the swing scales down.
@export var full_swing_speed: float = 8.0
## Arm pump forward/back at full swing.
@export var arm_swing: float = 38.0
## Extra elbow bend at full swing, bending most on the forward pump.
@export var arm_swing_elbow: float = 30.0
## Hand bob up/down at full swing, m.
@export var arm_bob: float = 0.025
## Thigh swing forward/back at full swing.
@export var leg_swing: float = 40.0
## Knee bend on the recovery half of each step at full swing.
@export var knee_bend: float = 75.0
## Footstep sounds start once the swing is at least this big (0..1), so shuffling is silent.
@export var step_min_swing: float = 0.15
## How quickly the swing size follows speed changes, 1/s.
@export var swing_blend_rate: float = 8.0

@export_group("Air")
## Arms raise forward this much when airborne (reach for a ledge).
@export var air_arm_raise: float = 45.0
## Elbows straighten this much when airborne.
@export var air_elbow_open: float = 35.0
## Thighs come up this much when airborne.
@export var air_leg_tuck: float = 30.0
## Knees bend this much when airborne.
@export var air_knee_tuck: float = 50.0
## Falling speed that gives the full air pose, m/s.
@export var full_air_fall_speed: float = 6.0
## How quickly the air pose blends in/out, 1/s.
@export var air_blend_rate: float = 10.0

@export_group("Inertia")
## Arms lag behind look turns: degrees of lag per degree turned this frame.
@export var look_sway_per_degree: float = 0.35
## Cap on look sway, degrees.
@export var look_sway_max: float = 8.0
## How quickly look sway settles, 1/s.
@export var look_sway_return_rate: float = 12.0
## Arms drop on landing: metres per m/s of fall speed.
@export var land_dip_per_speed: float = 0.008
## Cap on landing dip, m.
@export var land_dip_max: float = 0.08
## How quickly the landing dip recovers, 1/s.
@export var land_dip_return_rate: float = 9.0
## Idle breathing: arm rise and fall, m, and cycles per second.
@export var breath_amount: float = 0.004
@export var breath_rate: float = 0.3

@export_group("Look")
## Black tracksuit top and bottoms, fingerless gloves, white sneakers.
@export var sleeve_color: Color = Color(0.04, 0.04, 0.05)
@export var skin_color: Color = Color(0.78, 0.6, 0.48)
## Palm, knuckles and finger bases; fingertips stay bare (skin).
@export var glove_color: Color = Color(0.03, 0.03, 0.035)
@export var trousers_color: Color = Color(0.05, 0.05, 0.06)
## Stripe down the outside of each leg.
@export var stripe_color: Color = Color(0.92, 0.92, 0.92)
@export var stripe_width: float = 0.014
@export var shoe_color: Color = Color(0.93, 0.93, 0.92)
@export var sole_color: Color = Color(0.2, 0.2, 0.22)
@export var sole_height: float = 0.025
