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
	ALBEDO = vec3(0.89, 0.85, 0.69);
	ALPHA = ((1.0 - smoothstep(0.02, 0.08, edge)) * dash * 0.55 + 0.022) * fade;
}
