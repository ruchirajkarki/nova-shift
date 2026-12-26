shader_type spatial;
render_mode unshaded, shadows_disabled;
// A slice of a ball of sea-worn stone in four dimensions. The white vein is a flat sheet that
// runs through all of the ball, so each slice shows where that sheet is cut: in the next layer
// the vein lies a little further on, and one can see that it is the same stone.
#include "res://shaders/real.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform sampler2D lines : filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
// How far this slice is from the middle, and how large the ball is there.
uniform float w = 0.0;
uniform float whole = 3.4;
// 1 for one that moves: it has fire in its vein.
uniform float fire = 0.0;
varying vec3 way;
varying vec3 at;
varying vec3 inside;

const vec3 SHEET = vec3(0.36, 0.86, 0.36);

void vertex() {
	way = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	inside = mat3(MODEL_MATRIX) * VERTEX;
}

// Eight sides folded out into a square, the top one in the middle.
vec2 unfold(vec3 d) {
	d /= abs(d.x) + abs(d.y) + abs(d.z);
	vec2 q = d.xz;
	if (d.y < 0.0) {
		q = (1.0 - abs(d.zx)) * vec2(d.x >= 0.0 ? 1.0 : -1.0, d.z >= 0.0 ? 1.0 : -1.0);
	}
	return q * 0.5 + 0.5;
}

void fragment() {
	vec3 d = normalize(way);
	vec2 uv = unfold(d);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 c = texture(skin, uv).rgb * tint;
	vec3 lay = texture(lines, uv).rgb * 2.0 - 1.0;
	vec3 p = inside / whole;
	float bend = 0.045 * sin(p.x * 5.1 + p.z * 3.3 + 1.0) + 0.022 * sin(p.z * 11.0 - p.y * 7.0 + w)
		+ (lay.x - lay.z) * 0.05 + (c.g - 0.05) * 0.16;
	float off = dot(p, SHEET) + w / whole * 0.10 - 0.20 * length(p) + bend;
	// Never so wide or so near the end of a small slice that it looks like an eye.
	float wide = (0.070 + 0.018 * sin(p.x * 8.0 - p.z * 6.0)) * clamp(length(p) * 1.25, 0.45, 1.0);
	float soft = 0.012;
	float vein = smoothstep(wide + soft, wide - soft, abs(off));
	// A thread beside it.
	vein = max(vein, 0.8 * smoothstep(0.012 + soft, 0.012 - soft, abs(off - 0.17 + bend * 0.6)));
	vec3 quartz = mix(vec3(0.80, 0.77, 0.70), vec3(0.62, 0.60, 0.56), smoothstep(0.0, wide, abs(off)));
	quartz = mix(quartz, vec3(0.75, 0.06, 0.09), fire * 0.8);
	c = mix(c, quartz * (0.72 + c.g * 3.0), vein * 0.94);
#ifdef LITE
	vec3 n = d;
#else
	vec3 n = normalize(d + lay);
#endif
	// Its own underside is in the dark.
	float ao = mix(0.35, 1.0, smoothstep(-1.0, 0.2, d.y));
	vec3 light = lit(c, at, n, v, 0.40, 0.0, ao, 0.0);
#ifdef LITE
	light += sun * 0.35 * pow(max(0.0, dot(n, normalize(v + KEY))), 48.0);
#endif
	light += vec3(1.0, 0.12, 0.16) * vein * fire * 1.1;
	ALBEDO = light;
}
