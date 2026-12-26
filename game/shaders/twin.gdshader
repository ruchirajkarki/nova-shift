shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled;
// The parts of him that stand in the next layers.
uniform float fade = 0.0;
global uniform float clock;
varying float high;

void vertex() {
	high = VERTEX.y;
}

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, normalize(VIEW))), 1.6);
	float band = 0.65 + 0.35 * sin(high * 9.0 - clock * 2.6);
	ALBEDO = vec3(1.0, 0.36, 0.08) * rim * band;
	ALPHA = fade * 0.8;
}
