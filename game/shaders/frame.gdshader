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
	// Dark between the dashes, so that they can be seen on white stone too.
	float dash = max(1.0 - dashes, step(0.45, fract((at.x + at.y + at.z) * 1.6)));
	ALBEDO = tint.rgb * mix(0.04, 1.0, dash);
	ALPHA = tint.a * mix(0.7, 1.0, dash);
}
