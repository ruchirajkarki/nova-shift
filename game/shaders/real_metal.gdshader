shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Hammered bronze, green where the weather got in. The pleats can fold away from the left,
// like a fan being closed from both sides.
#include "res://shaders/real.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform sampler2D lines : filter_linear_mipmap;
// How far they have folded away from the left, as an angle.
uniform float part = 0.0;
uniform float flash = 0.0;
varying vec3 at;
varying float from_left;

void vertex() {
	float a = atan(VERTEX.y, -VERTEX.x);
	from_left = a;
	float s = sign(a) + step(a, 0.0) * step(0.0, a);
	float to = part * (1.0 - smoothstep(0.0, 1.5, abs(a)));
	float c = cos(-s * to);
	float d = sin(-s * to);
	VERTEX.xy = mat2(vec2(c, d), vec2(-d, c)) * VERTEX.xy;
	VERTEX.x = max(VERTEX.x, -1.62);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// The two halves let go of each other in the middle.
	if (part > 0.02 && abs(from_left) < 0.1) {
		discard;
	}
	vec4 c = texture(skin, UV);
	vec3 lay = texture(lines, UV).rgb;
	vec3 u = unpack(lay);
	vec3 n = normalize(TANGENT * u.x + BINORMAL * u.y + NORMAL * u.z);
	n = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float ao = lay.b * (0.35 + 0.65 * lay.b);
	vec3 light = lit(c.rgb, at, n, v, mix(0.75, 0.34, c.a), c.a * 0.85, ao, 0.0);
	light += c.rgb * c.a * vec3(1.0, 0.25, 0.2) * flash * ao;
	ALBEDO = light;
}
