shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// What he would keep if he went flat right here.
uniform float fade = 0.0;
uniform vec2 size = vec2(1.0);
global uniform float clock;

void fragment() {
	vec2 p = UV * size;
	vec2 e = min(p, size - p);
	float edge = min(e.x, e.y);
	float along = e.x < e.y ? p.y : p.x;
	float dash = step(0.45, fract(along * 0.9 - clock * 0.12));
	float line = 1.0 - smoothstep(0.02, 0.08, edge);
	// Dark between the dashes, so that they can be seen on white stone too.
	ALBEDO = vec3(0.89, 0.85, 0.69) * mix(1.0, mix(0.04, 1.0, dash), line);
	ALPHA = (line * mix(0.45, 0.65, dash) + 0.022) * fade;
}
