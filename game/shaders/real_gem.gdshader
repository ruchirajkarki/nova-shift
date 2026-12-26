shader_type spatial;
render_mode blend_mix, unshaded, shadows_disabled, cull_disabled;
// A clear stone with a light in it: what is behind bends, its faces mirror the canyon.
#include "res://shaders/real.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.66, 0.93, 0.79);
uniform float fade = 1.0;
global uniform float clock;
varying vec3 body;

void vertex() {
	body = VERTEX;
}

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(FRONT_FACING ? NORMAL : -NORMAL, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float edge = pow(1.0 - abs(dot(n, v)), 3.0);
	vec3 in_ = refract(-v, n, 0.62);
	vec2 at = vec2(atan(in_.x, -in_.z) * 0.15915 + 0.5, acos(clamp(in_.y, -1.0, 1.0)) * 0.3183);
	vec3 through = textureLod(around, at, 1.0).rgb * tint * 2.2;
	float core = exp(-dot(body * vec3(1.6, 0.9, 1.6), body * vec3(1.6, 0.9, 1.6)) * 3.0) * (0.85 + 0.15 * sin(clock * 1.8));
	float face = 0.35 + 0.65 * max(0.0, dot(n, normalize(vec3(-0.5, 0.35, 0.8))));
	vec3 c = (through * 0.5 + vec3(0.10, 0.62, 0.40) * (0.10 + core * 0.95)) * face;
	c += mirror(v, n, 0.03) * (0.25 + edge * 1.2) + sun * shine(n, v, KEY, 0.12) * 0.7;
	ALBEDO = c;
	ALPHA = fade;
}
