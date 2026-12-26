shader_type spatial;
render_mode unshaded, shadows_disabled;
// A slice of a ball of rock in four dimensions. The rings inside it are cut by the hidden
// axis, and slide over its skin as the slice moves.
#include "res://shaders/real.gdshaderinc"
#include "res://shaders/real_sides.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.8);
uniform float w = 0.0;
// 1 for one that moves: it has fire in its rings.
uniform float fire = 0.0;
varying vec3 skin_at;
varying vec3 at;

void vertex() {
	skin_at = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 round_ = (MODEL_MATRIX * vec4(skin_at, 0.0)).xyz;
	Side s = side_at(round_ + w * vec3(0.31, 0.17, 0.23), n);
	float ring = abs(fract(skin_at.y * 2.2 + w * 0.55 + 0.12 * sin(skin_at.x * 4.0 + w)) - 0.5) * 2.0;
	float groove = smoothstep(0.80, 0.97, ring);
	vec3 c = lit(s.colour * tint * (1.0 - groove * 0.75), at, s.n, v, 0.75, 0.0, s.ao * (1.0 - groove * 0.5), 0.0);
	c += tint * (groove * mix(0.10, 1.5, fire) + pow(1.0 - s.ao, 2.0) * fire * 1.3);
	c += tint * pow(1.0 - max(0.0, dot(n, v)), 3.0) * 0.35;
	ALBEDO = c;
}
