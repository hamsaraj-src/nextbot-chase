shader_type canvas_item;
// Fisheye-style barrel distortion plus rotational motion blur over the 3D view.
// Corners map to corners (nothing is cropped); the centre is magnified and the edges squeezed.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap, repeat_disable;
// 0 = none; ~0.15 = strong action-camera look.
uniform float distortion = 0.12;
// Screen width / height, so the curve is round on any aspect ratio.
uniform float aspect = 1.7778;
// Blur streak in UV units (from camera turn speed); zero = no blur.
uniform vec2 blur = vec2(0.0);
uniform int blur_samples : hint_range(1, 12) = 6;

void fragment() {
	vec2 offset = SCREEN_UV - 0.5;
	vec2 rounded = vec2(offset.x * aspect, offset.y);
	vec2 corner = vec2(0.5 * aspect, 0.5);
	float scale = (1.0 + distortion * dot(rounded, rounded)) / (1.0 + distortion * dot(corner, corner));
	vec2 uv = 0.5 + offset * scale;
	vec3 colour;
	if (length(blur) < 0.0005 || blur_samples <= 1) {
		colour = texture(screen_texture, uv).rgb;
	} else {
		colour = vec3(0.0);
		for (int i = 0; i < blur_samples; i++) {
			float t = float(i) / float(blur_samples - 1) - 0.5;
			colour += texture(screen_texture, clamp(uv + blur * t, vec2(0.0), vec2(1.0))).rgb;
		}
		colour /= float(blur_samples);
	}
	COLOR = vec4(colour, 1.0);
}
