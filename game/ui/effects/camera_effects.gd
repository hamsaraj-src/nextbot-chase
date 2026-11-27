class_name CameraEffects
extends CanvasLayer
## Fisheye lens and turn motion blur over the 3D view (below every UI layer). Blur follows how far
## the active camera turned since the last frame. Off when Settings > Display > Lens & motion blur
## is off.

@export var tuning: CameraEffectsTuning

var _previous_basis: Basis = Basis.IDENTITY
var _has_previous: bool = false
var _blur: Vector2 = Vector2.ZERO

@onready var _lens: ColorRect = $Lens
@onready var _material: ShaderMaterial = _lens.material as ShaderMaterial


func _ready() -> void:
	Settings.changed.connect(_apply_settings)
	_apply_settings()


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var size: Vector2 = get_viewport().get_visible_rect().size
	_material.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	_material.set_shader_parameter("distortion", tuning.distortion)
	_material.set_shader_parameter("blur_samples", tuning.blur_samples)
	var target: Vector2 = Vector2.ZERO
	if camera:
		var basis: Basis = camera.global_basis.orthonormalized()
		if _has_previous:
			target = blur_vector(_previous_basis, basis, tuning)
		_previous_basis = basis
		_has_previous = true
	_blur = _blur.lerp(target, 1.0 - exp(-tuning.blur_smoothing * delta))
	_material.set_shader_parameter("blur", _blur)


## Screen-space blur streak for a camera that turned from `before` to `after` this frame:
## horizontal for yaw, vertical for pitch, capped at blur_max.
static func blur_vector(before: Basis, after: Basis, t: CameraEffectsTuning) -> Vector2:
	var forward_before: Vector3 = -before.z
	var forward_after: Vector3 = -after.z
	var yaw: float = rad_to_deg(Vector2(forward_before.x, forward_before.z).angle_to(Vector2(forward_after.x, forward_after.z)))
	var pitch: float = rad_to_deg(asin(clampf(forward_after.y, -1.0, 1.0)) - asin(clampf(forward_before.y, -1.0, 1.0)))
	return (Vector2(yaw, -pitch) * t.blur_per_degree).limit_length(t.blur_max)


func _apply_settings() -> void:
	visible = Settings.data.camera_effects
