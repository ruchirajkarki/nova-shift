shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// A dashed circle on a square, always about as thick whatever its size.
uniform vec4 tint : source_color = vec4(1.0);
uniform float radius = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p) * radius;
	float a = smoothstep(0.035, 0.012, abs(r - radius + 0.04));
	a *= step(0.45, fract(atan(p.y, p.x) / 6.28318 * floor(radius * 26.0)));
	ALBEDO = tint.rgb;
	ALPHA = a * tint.a;
}
