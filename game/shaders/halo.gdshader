shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Light with no surface. Always turned to the camera.
uniform vec4 tint : source_color = vec4(1.0);

void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s.x, INV_VIEW_MATRIX[1] * s.y, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float r = min(1.0, length(UV - 0.5) * 2.0);
	float v = pow(1.0 - r, 2.6) * 0.75 + pow(max(0.0, 1.0 - r * 4.5), 1.5) * 0.5;
	ALBEDO = tint.rgb;
	ALPHA = v * tint.a;
}
