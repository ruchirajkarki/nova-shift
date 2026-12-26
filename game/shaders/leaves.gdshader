shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
// Leaves that breathe. On a line only what is level with him is left of them.
#include "res://shaders/real.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.36, 0.47, 0.20);
uniform float spark = 0.0;
uniform float level = 0.0;
global uniform float clock;
varying vec3 at;
varying vec3 lean;
varying float shade_;

void vertex() {
	float seen = 1.0 - spark * step(0.6, abs(MODEL_MATRIX[3].y - level));
	float a = sin(clock * 1.1 + INSTANCE_CUSTOM.x * 190.0) * 0.07;
	mat2 turn = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xy = turn * VERTEX.xy * max(0.001, seen);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lean = MODEL_NORMAL_MATRIX * NORMAL;
	shade_ = INSTANCE_CUSTOM.x;
}

void fragment() {
	vec3 n = normalize(lean);
	n = n.z < 0.0 ? -n : n;
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	// A pale rib down the middle, and the sun coming through from behind.
	float rib = 1.0 - smoothstep(0.0, 0.10, abs(UV.x - 0.5));
	vec3 c = tint * (0.35 + 0.8 * UV.y) * (1.0 + rib * 0.6) * (0.75 + 0.5 * fract(shade_ * 7.7));
	ALBEDO = lit(c, at, normalize(n + vec3(UV.x - 0.5, 0.0, 0.0) * 1.4), v, 0.55, 0.0, 0.35 + 0.65 * UV.y, 0.0) + c * sun * 0.18 * UV.y;
}
