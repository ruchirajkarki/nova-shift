shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_always, shadows_disabled;
// The parts of him in the next layers, when a room lies open: himself, in glowing glass. Rose
// where something is in the way of one.
uniform float fade = 0.0;
uniform float bad = 0.0;
global uniform float clock;
varying float high;

void vertex() {
	high = VERTEX.y;
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = pow(1.0 - facing, 1.4);
	float band = 0.88 + 0.12 * sin(high * 7.0 - clock * 2.2);
	vec3 ember = mix(vec3(0.72, 0.17, 0.02), vec3(1.0, 0.62, 0.22), rim) * band;
	ALBEDO = mix(ember, vec3(1.0, 0.10, 0.16) * (0.6 + rim), bad);
	ALPHA = fade * mix(0.62, 0.95, max(rim, bad));
}
