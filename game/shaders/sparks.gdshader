shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Each spark knows where it left from, how fast and when. The rest is worked out here.
uniform float now = 0.0;
varying float left;
varying vec3 tone;

varying vec2 corner;

void vertex() {
	corner = VERTEX.xy * 2.0;
	float age = now - INSTANCE_CUSTOM.w;
	float life = COLOR.a * 1.3;
	left = age < 0.0 ? 0.0 : life - age;
	vec3 p = MODEL_MATRIX[3].xyz + INSTANCE_CUSTOM.xyz * (1.0 - exp(-2.6 * max(0.0, age))) / 2.6;
	vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	v.xy += VERTEX.xy * max(0.0, left) * 0.42;
	POSITION = PROJECTION_MATRIX * v;
	tone = COLOR.rgb;
}

void fragment() {
	float a = pow(max(0.0, 1.0 - length(corner)), 2.0);
	ALBEDO = tone * a * clamp(left * 2.0, 0.0, 1.0);
	ALPHA = 1.0;
}
