shader_type spatial;
render_mode unshaded, shadows_disabled;
// A wet dark eye with a ring of amber in it, and a lid of the same skin that slides over it.
#include "res://shaders/real.gdshaderinc"
uniform vec2 look = vec2(0.0);
uniform float open = 1.0;
uniform vec3 iris : source_color = vec3(0.95, 0.45, 0.08);
uniform vec3 lid : source_color = vec3(0.62, 0.13, 0.03);
// How much of the ball the iris takes, and how far the pupil is open.
uniform float wide = 0.80;
uniform float pupil = 0.62;
uniform float slit = 0.0;
// The bright spot of the sky in it: 1 is a point.
uniform float glint = 0.965;
varying vec3 at;
varying vec3 ball;
global uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ball = VERTEX;
}

void fragment() {
	vec3 b = normalize(ball);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 q = b.xy - look * 0.42;
	float r = length(q);
	float a = atan(q.y, q.x);
	float strand = texture(grain, vec2(a * 0.95, r * 0.10)).r * 0.55 + texture(grain, vec2(a * 3.1, r * 0.16 + 0.3)).g * 0.65;
	strand = smoothstep(0.25, 0.95, strand) * (0.55 + 0.9 * texture(grain, b.xy * 0.9).b);
	float hole = mix(r / pupil, length(q * vec2(1.0, slit > 0.0 ? 5.5 : 1.0)) / pupil, step(0.01, slit));
	float in_ = smoothstep(0.93, 1.07, hole);
	float out_ = smoothstep(wide, wide * 0.86, r);
	vec3 c = mix(vec3(0.018, 0.009, 0.006), vec3(0.0), 1.0 - out_);
	c = mix(c, mix(iris * vec3(0.32, 0.2, 0.16), iris * vec3(0.95, 0.88, 0.75), strand) * (0.45 + 0.6 * smoothstep(-0.8, 0.6, -b.y)) * (0.45 + 0.75 * smoothstep(wide, pupil, r)), in_ * out_);
	c = mix(vec3(0.004, 0.002, 0.002), c, max(in_, 1.0 - out_));
	vec3 light = c * (0.9 + 1.4 * max(0.0, dot(n, KEY)));
	light += iris * in_ * out_ * strand * strand * 0.22;
	float edge = pow(1.0 - max(0.0, dot(n, v)), 5.0);
	light += mirror(v, n, 0.05) * (0.09 + edge * 0.7);
	light += sun * (shine(n, v, KEY, 0.13) * 0.55 + smoothstep(glint, glint + 0.35 * (1.0 - glint), dot(n, normalize(v + normalize(vec3(-0.5, 0.55, 0.9))))) * 1.5);
	// The lids meet a little below the middle.
	float top = mix(-0.12, 1.02, open);
	float bottom = mix(-0.14, -0.98, open);
	float y = b.y + b.x * b.x * 0.16;
	float shut = max(smoothstep(top - 0.03, top + 0.03, y), 1.0 - smoothstep(bottom - 0.03, bottom + 0.03, y));
	float crease = texture(grain, vec2(b.x * 0.5, y * 1.3)).g;
	vec3 skin_ = lit(lid * (0.7 + crease * 0.7), at, n, v, 0.4, 0.0, 0.85, 1.0);
	skin_ *= 0.55 + 0.45 * smoothstep(0.0, 0.13, min(abs(y - top), abs(y - bottom)));
	light *= 0.45 + 0.55 * smoothstep(0.0, 0.35, top - y);
	ALBEDO = mix(light, skin_, shut);
}
