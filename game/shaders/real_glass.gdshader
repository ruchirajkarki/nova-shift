shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_back, shadows_disabled;
// A thick pane: clear in the middle, coloured and bright where the light runs along its
// edges, with the place around it in its face.
#include "res://shaders/block.gdshaderinc"
#include "res://shaders/real.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.56, 0.61, 0.57);
uniform float body = 0.34;
global uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying vec3 local;
varying vec3 lean;

void vertex() {
	VERTEX = block_point(VERTEX, NORMAL);
	local = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lean = NORMAL;
}

void fragment() {
	vec3 n = normalize(lean);
	vec3 a = abs(n);
	vec3 in_ = size_half - abs(local);
	float edge = a.y > 0.6 ? min(in_.x, in_.z) : (a.x > 0.6 ? min(in_.y, in_.z) : min(in_.x, in_.y));
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	// Old glass is never quite flat, and small things are caught in it.
	vec2 g = a.y > 0.6 ? at.xz : (a.x > 0.6 ? at.zy : at.xy);
	vec3 wave = texture(grain, g * 0.021).rgb - 0.5;
	n = normalize(n + wave.xyz * 0.10);
	float seed = smoothstep(0.72, 0.86, texture(grain, g * 0.19 + 0.4).b);
	float rim = pow(1.0 - max(0.0, dot(v, n)), 3.0);
	float line = 1.0 - smoothstep(0.0, 0.10, edge);
	float halo = exp(-edge * 2.4);
	vec3 c = lit(tint, at, n, v, 0.85, 0.0, 1.0, 0.0) * 0.75;
	c += tint * (line * 0.65 + halo * 0.22 + seed * 0.10);
	float cover = body * (0.5 + halo * 0.75 + seed * 0.3) + line * 0.45;
#ifndef LITE
	c += mirror(v, n, 0.08) * (0.25 + rim * 1.4) + sun * shine(n, v, KEY, 0.16) * 0.6;
	cover += rim * 0.45;
#endif
	ALBEDO = c;
	ALPHA = min(0.96, cover);
}
