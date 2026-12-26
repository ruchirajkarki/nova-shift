shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled;
// The Line itself, warm where Nova is and dim far from him.
uniform float fade = 1.0;
uniform float from = 0.0;
uniform float to = 1.0;
uniform float axis = 0.0;
global uniform vec3 nova_at;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = distance(at, nova_at);
	float p = mix(at.x, at.z, axis);
	float outside = max(0.0, max(from - p, p - to));
	float near = 1.0 / (1.0 + d * d * 0.03);
	vec3 c = mix(vec3(0.52, 0.48, 0.37), vec3(1.0, 0.32, 0.06), near) * (0.2 + near);
	float tick = 0.7 + 0.3 * step(0.08, abs(fract(p) - 0.5));
	ALBEDO = c * tick;
	ALPHA = fade * exp(-outside * 0.45);
}
