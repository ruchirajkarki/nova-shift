shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform float drift = 0.0;
uniform float falling = 1.0;
global uniform vec3 nova_at;
varying float bright;

varying vec2 corner;

void vertex() {
	corner = VERTEX.xy * 2.0;
	float seed = INSTANCE_CUSTOM.x;
	vec3 p = MODEL_MATRIX[3].xyz;
	p += vec3(sin(drift * 0.21 + seed * 40.0), sin(drift * 0.17 + seed * 71.0), cos(drift * 0.19 + seed * 23.0)) * 1.3;
	p.y += (fract(seed * 7.0 - drift * 0.012 * falling) - 0.5) * 7.0;
	float d = distance(p, nova_at);
	bright = (0.1 + 1.1 / (1.0 + d * d * 0.09)) * (0.35 + 0.65 * fract(seed * 13.0));
	float size = 0.07 + 0.12 * fract(seed * 91.0);
	vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	v.xy += VERTEX.xy * size;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	float a = pow(max(0.0, 1.0 - length(corner)), 3.0);
	// Added light: how much of it there is goes in the colour itself.
	ALBEDO = vec3(1.0, 0.71, 0.42) * a * bright * 0.9;
	ALPHA = 1.0;
}
