shader_type spatial;
render_mode unshaded, shadows_disabled;
// Nova's skin: damp, a little see-through where it is thin, coal at the tips with fire in
// its cracks.
#include "res://shaders/real.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform sampler2D lines : filter_linear_mipmap;
uniform float fire = 1.0;
global uniform float clock;
varying vec3 at;
varying vec3 body;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	body = VERTEX;
}

void fragment() {
	vec4 c = texture(skin, UV);
	vec3 lay = texture(lines, UV).rgb;
	vec3 u = unpack(lay);
	vec3 n = normalize(TANGENT * u.x + BINORMAL * u.y + NORMAL * u.z);
	n = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 smooth_ = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float coal = 1.0 - smoothstep(0.02, 0.16, c.r);
	vec3 light = lit(c.rgb, at, n, v, mix(0.36, 0.7, coal), 0.0, lay.b, 1.0);
	// Light that goes in on one side and comes out red on the other.
	float wrap = max(0.0, dot(smooth_, KEY) * 0.5 + 0.5);
	light += c.rgb * vec3(1.0, 0.28, 0.08) * wrap * wrap * 0.4 * (1.0 - coal) * lay.b;
	float rim = pow(1.0 - abs(dot(smooth_, v)), 3.0);
	light += c.rgb * vec3(1.0, 0.45, 0.2) * rim * 0.9 * (1.0 - coal);
	// The fire breathes, and runs along the cracks.
	float breath = 0.82 + 0.18 * sin(clock * 2.1) + 0.12 * sin(clock * 7.3 + body.y * 9.0 + body.x * 5.0);
	float g = c.a * breath * fire;
	light += vec3(1.0, 0.22, 0.03) * g * 2.6 + vec3(1.0, 0.62, 0.22) * g * g * 2.4;
	ALBEDO = light;
}
