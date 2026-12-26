shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;

void fragment() {
	float side = 1.0 - abs(UV.y * 2.0 - 1.0);
	float a = pow(1.0 - UV.x, 1.4) * smoothstep(0.0, 0.7, side);
	ALBEDO = mix(vec3(1.0, 0.5, 0.12), vec3(1.0, 0.1, 0.01), UV.x);
	ALPHA = a;
}
