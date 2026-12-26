shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_always, shadows_disabled;
// One stuff without a picture of its own: gold, polished bronze, dark horn.
#include "res://shaders/real.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.0);
uniform float rough = 0.3;
uniform float metal = 1.0;
uniform vec3 fire : source_color = vec3(0.0);
uniform float fade = 1.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	ALBEDO = lit(tint, at, n, v, rough, metal, 1.0, 0.0) + fire;
	ALPHA = fade;
}
