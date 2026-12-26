shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Cut stone from the kit, cut off where the room folds away.
#include "res://shaders/real.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform sampler2D lines : filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
// What shines out of the joints of a guardian's wall.
uniform vec3 seam : source_color = vec3(0.0);
uniform vec3 low = vec3(-1000.0);
uniform vec3 high = vec3(1000.0);
uniform float cut = 0.0;
// 1 where walls stand on a floor: they are darker down there.
uniform float stands = 0.0;
// The shadows of the walls on this floor, and the part of the room they were drawn for.
uniform sampler2D shade : filter_linear, repeat_disable, hint_default_black;
uniform vec4 shaded = vec4(0.0);
varying vec3 at;
varying vec3 local;

void vertex() {
	local = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (cut > 0.5 && (any(lessThan(local, low)) || any(greaterThan(local, high)))) {
		discard;
	}
	vec3 lay = texture(lines, UV).rgb;
	vec3 smooth_ = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
#ifdef LITE
	vec3 n = smooth_;
#else
	vec3 u = unpack(lay);
	vec3 n = normalize(TANGENT * u.x + BINORMAL * u.y + NORMAL * u.z);
	n = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
#endif
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 c = texture(skin, UV).rgb * tint * COLOR.rgb;
	float ao = lay.b * mix(1.0, 0.45 + 0.55 * smoothstep(0.4, 1.9, at.y), stands);
	vec2 under = vec2(0.0);
	if (shaded.z > 0.0 && at.y > 0.3) {
		under = texture(shade, (at.xz - shaded.xy) / shaded.zw).rg;
	}
	vec3 light = lit_under(under.r, c, at, n, v, 0.82, 0.0, ao * (1.0 - under.g), 0.0);
	light += seam * pow(1.0 - lay.b, 2.0) * (1.0 - hush * 0.7);
	ALBEDO = FRONT_FACING ? light : c * 0.12;
}
