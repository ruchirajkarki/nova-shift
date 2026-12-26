shader_type spatial;
render_mode unshaded, shadows_disabled;
// Still water: dark below, the sky on top, and hardly a ripple.
#include "res://shaders/place.gdshaderinc"
global uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
global uniform float clock;
uniform vec3 deep : source_color = vec3(0.13, 0.30, 0.30);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 slope = texture(grain, at.xz * 0.045 + clock * vec2(0.006, 0.004)).rg
		+ texture(grain, at.zx * 0.071 - clock * vec2(0.005, 0.003)).rg - 1.0;
	vec3 n = normalize(vec3(slope.x * 0.16, 1.0, slope.y * 0.16));
	float edge = 0.06 + 0.94 * pow(1.0 - max(0.0, dot(n, v)), 5.0);
#ifdef LITE
	ALBEDO = seen(mix(deep * 0.6, from_above, edge + slope.x * 0.1));
#else
	ALBEDO = seen(deep * 0.6 + mirror(v, n, 0.1) * edge * 6.0 + sun * shine(n, v, KEY, 0.2) * 0.4);
#endif
}
