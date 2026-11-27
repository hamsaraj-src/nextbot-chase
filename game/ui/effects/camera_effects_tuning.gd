class_name CameraEffectsTuning
extends Resource
## Lens look over the 3D view: fisheye-style barrel distortion and motion blur from turning.
## Edit camera_effects_tuning.tres. Players can switch both off in Settings > Display.

## Barrel distortion strength (0 = flat; 0.15 = strong action-camera look).
@export_range(0.0, 0.5) var distortion: float = 0.12
## Blur streak per degree turned in one frame, as a fraction of the screen.
@export var blur_per_degree: float = 0.0035
## Longest blur streak, fraction of the screen.
@export var blur_max: float = 0.028
## Texture taps along the streak (more = smoother, slower).
@export_range(1, 12) var blur_samples: int = 10
## How quickly the streak follows turn speed, 1/s.
@export var blur_smoothing: float = 20.0
