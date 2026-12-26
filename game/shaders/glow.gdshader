shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 1.0;

void fragment() {
	ALBEDO = tint.rgb * power;
	ALPHA = tint.a;
}
