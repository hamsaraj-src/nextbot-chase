class_name ChaserLook
extends Resource
## Anatomy, face, colours and motion of a 3D chaser creature (ChaserFigure): a hunched humanoid
## with jointed long arms and legs, clawed fingers and a creepy face. One .tres per bot, referenced
## from its NextbotData. Lengths in metres, angles in degrees. Keep the total height under ~2.4 m
## so creatures fit through doorways.

enum Mouth { GRIN, GAPE, SLIT }

@export_group("Body")
## Floating creatures have no legs (a ragged trail instead) and bob instead of walking.
@export var floats: bool = false
@export var thigh_length: float = 0.6
@export var shin_length: float = 0.6
@export var leg_radius: float = 0.045
## Knee bend at rest; walking adds more on each step.
@export var knee_bend: float = 12.0
@export var foot_length: float = 0.24
@export var hip_width: float = 0.11
@export var torso_length: float = 0.55
@export var chest_size: Vector3 = Vector3(0.34, 0.42, 0.22)
## Torso tipped forward, degrees.
@export var hunch: float = 25.0
## Visible ribs across the chest.
@export var ribs: bool = true
@export var neck_length: float = 0.18
## Head pushed forward of the shoulders, m.
@export var head_forward: float = 0.08
## Head size (x, y, z): taller than wide reads as gaunt.
@export var head_size: Vector3 = Vector3(0.26, 0.34, 0.27)
@export var shoulder_width: float = 0.22
@export var upper_arm_length: float = 0.62
@export var forearm_length: float = 0.62
@export var arm_radius: float = 0.032
## Elbow bend at rest, degrees.
@export var elbow_bend: float = 15.0
@export var hand_size: Vector3 = Vector3(0.07, 0.1, 0.03)
@export_range(0, 5) var finger_count: int = 4
@export var finger_length: float = 0.2
@export var finger_radius: float = 0.01
## Ragged trail under a floating creature: length and width at the top.
@export var trail_length: float = 0.9
@export var trail_width: float = 0.4

@export_group("Face")
## 0 = blank, 1 = one huge eye, 2 = a pair.
@export_range(0, 2) var eye_count: int = 2
@export var eye_socket_radius: float = 0.045
@export var eye_spacing: float = 0.065
## Glowing pupil size as a share of the socket.
@export var pupil_scale: float = 0.3
@export var mouth: Mouth = Mouth.GRIN
## Mouth width as a share of the head width, and its height, m.
@export var mouth_width: float = 0.85
@export var mouth_height: float = 0.05
@export_range(0, 24) var teeth_count: int = 12

@export_group("Colours")
@export var skin: Color = Color(0.78, 0.78, 0.74)
## Darker skin tone for ribs and joints.
@export var skin_shadow: Color = Color(0.55, 0.55, 0.52)
@export var torso_colour: Color = Color(0.78, 0.78, 0.74)
@export var legs_colour: Color = Color(0.12, 0.11, 0.1)
@export var socket: Color = Color(0.02, 0.02, 0.02)
## Pupils are unshaded so they seem to glow in the dark.
@export var pupil_glow: Color = Color(1, 1, 0.92)
@export var mouth_inside: Color = Color(0.12, 0.02, 0.02)
@export var teeth: Color = Color(0.9, 0.87, 0.75)
@export var claws: Color = Color(0.15, 0.13, 0.1)

@export_group("Motion")
## Claps per second while chasing; hands meet in front of the chest.
@export var clap_rate: float = 2.0
## How far forward the arms come up for the clap, degrees from hanging.
@export var clap_raise: float = 70.0
## How far the arms open between claps, degrees outward.
@export var clap_open: float = 30.0
## Ground covered per stride (two steps), m.
@export var stride_length: float = 2.2
@export var leg_swing: float = 32.0
## Extra knee bend while a leg swings forward.
@export var knee_swing: float = 45.0
@export var bounce: float = 0.05
## Extra forward lean at full speed, degrees.
@export var lean: float = 10.0
## Seconds between sudden head twitches (random in this range), and how far they snap, degrees.
@export var twitch_interval: Vector2 = Vector2(1.2, 3.5)
@export var twitch_angle: float = 28.0
## How long a twitch holds before the head settles back, s.
@export var twitch_hold: float = 0.35
## Jaw opening (GAPE mouths): degrees open at the widest, and chomps per second.
@export var jaw_open: float = 35.0
@export var jaw_rate: float = 1.6
## Float bob height and rate (floating creatures only).
@export var float_height: float = 0.5
@export var float_bob: float = 0.1
@export var float_bob_rate: float = 1.0


## Shoulder to fingertips, arms straight.
func arm_reach() -> float:
	return upper_arm_length + forearm_length + hand_size.y + finger_length * 0.5


## Floor to hip joint while standing.
func hip_height() -> float:
	if floats:
		return float_height + trail_length
	return (thigh_length + shin_length) * cos(deg_to_rad(knee_bend) * 0.5)
