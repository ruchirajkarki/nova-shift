shader_type spatial;
render_mode unshaded, shadows_disabled;
// Hide, cloth and old skin: everybody but Nova and the King. What glows from inside is in the
// skin's fourth channel.
#include "res://shaders/real.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap;
uniform sampler2D lines : filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 fire : source_color = vec3(0.0);
uniform float rough = 0.6;
// Up to three wounds the light comes out of, and how far along the body the first one is.
uniform float cracks = 0.0;
uniform float flash = 0.0;
global uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying vec3 body;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	body = VERTEX;
}

void fragment() {
	vec4 c = texture(skin, UV);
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
	vec3 light = lit(c.rgb * tint, at, n, v, rough, 0.0, lay.b, 0.0);
	light += c.rgb * tint * from_above * pow(1.0 - max(0.0, dot(smooth_, v)), 3.0) * 0.7 * lay.b;
	light += fire * c.a * c.a * 2.0;
	if (cracks > 0.0) {
		float jag = texture(grain, vec2(body.y * 0.11, body.z * 0.09 + 0.3)).r - 0.5;
		for (int i = 0; i < 3; i++) {
			if (float(i) < cracks) {
				float d = abs(body.x - 2.6 - float(i) * 1.9 + jag * 1.6 + body.y * 0.22);
				light = mix(light, vec3(1.0, 0.78, 0.5) * 2.2, 1.0 - smoothstep(0.03, 0.10, d));
				light += vec3(1.0, 0.36, 0.12) * exp(-d * 5.0) * 0.5;
			}
		}
	}
	light += fire * flash * (0.12 + c.a);
	ALBEDO = mix(light, vec3(dot(light, vec3(0.3, 0.55, 0.15))) * vec3(0.84, 0.95, 1.0), hush * 0.6);
}
