shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// The twelve edges of a box as thin bars. VERTEX is the corner, NORMAL how the bar is thick.
uniform vec3 size_half = vec3(0.5);
uniform float thick = 0.012;
uniform vec4 tint : source_color = vec4(1.0);
uniform float dashes = 0.0;
varying vec3 at;

void vertex() {
	VERTEX = VERTEX * size_half + NORMAL * thick;
	at = VERTEX;
}

void fragment() {
	ALBEDO = tint.rgb;
	float a = tint.a;
	if (dashes > 0.5) {
		a *= step(0.45, fract((at.x + at.y + at.z) * 1.6));
	}
	ALPHA = a;
}
