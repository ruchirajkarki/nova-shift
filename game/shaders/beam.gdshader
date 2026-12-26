shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back, shadows_disabled;
// Hard light: brightest near where it comes from, with slow dust in it.
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 size_half = vec3(0.5);
global uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
global uniform float clock;
global uniform float hush;
varying vec3 at;

void vertex() {
	at = VERTEX;
	VERTEX *= size_half * 2.0;
}

void fragment() {
	float along = at.x + 0.5;
	vec3 here = at * size_half * 2.0;
	float dust = texture(grain, vec2(here.x * 0.05 - clock * 0.012, (here.y + here.z) * 0.08)).r;
	vec3 in_ = size_half - abs(here);
	float edge = min(max(in_.x, in_.y), max(min(in_.x, in_.y), in_.z));
	float a = tint.a * (0.5 + 0.5 * (1.0 - along)) * (0.5 + dust * 0.9) * (1.0 - hush * 0.5);
	a *= 1.0 + 1.2 * (1.0 - smoothstep(0.02, 0.12, edge));
	ALBEDO = tint.rgb * a;
	ALPHA = 1.0;
}
