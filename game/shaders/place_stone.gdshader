shader_type spatial;
render_mode cull_disabled;
// Cut stone from the kit, made of what this place is made of, in real light.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D lines : filter_linear_mipmap_anisotropic;
uniform sampler2D stuff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D over : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform vec3 over_tint = vec3(1.0);
uniform float across = 5.0;
uniform float over_across = 5.0;
// How much of the second stuff lies on it, on top and in the joints.
uniform float cover = 0.0;
uniform float sat = 1.0;
uniform float own_share = 0.45;
// Sun that came through leaves.
uniform float dapple = 0.0;
uniform float rough = 0.85;
uniform float over_rough = 0.9;
uniform vec3 low = vec3(-1000.0);
uniform vec3 high = vec3(1000.0);
uniform float cut = 0.0;
global uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying vec3 local;
varying vec3 lean;
void vertex() { local = VERTEX; at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lean = MODEL_NORMAL_MATRIX * NORMAL; }
void fragment() {
	if (cut > 0.5 && (any(lessThan(local, low)) || any(greaterThan(local, high)))) discard;
	vec3 lay = texture(lines, UV).rgb;
	vec3 own = texture(skin, UV).rgb;
	vec3 a = abs(normalize(lean));
	vec2 g = a.y > max(a.x, a.z) ? at.xz : (a.x > a.z ? at.zy : at.xy);
	// Every stone is cut from another part of the rock.
	vec2 shift = COLOR.rg * 7.3 + COLOR.b * 3.1;
	vec3 s = texture(stuff, g / across + shift).rgb;
	s = mix(vec3(dot(s, vec3(0.3, 0.55, 0.15))), s, sat);
	vec3 b = texture(bumps, g / across + shift).rgb * 2.0 - 1.0;
	vec3 u = vec3(lay.xy * 2.0 - 1.0, 0.0);
	u.z = sqrt(max(0.05, 1.0 - dot(u.xy, u.xy)));
	vec3 c = s * tint * mix(vec3(1.0), own * 1.7, own_share) * (0.82 + 0.36 * COLOR.r);
	float gr = texture(grain, g * 0.07).r * 0.55 + texture(grain, g * 0.23).g * 0.3 + texture(grain, g * 0.9).b * 0.15;
	float lie = smoothstep(0.86, 0.30, lay.b + (gr - 0.5) * 0.9 - cover * 0.5 + 0.25 * (1.0 - a.y)) * step(0.01, cover);
	c = mix(c, texture(over, g / over_across).rgb * over_tint, lie);
	NORMAL_MAP = vec3(normalize(vec3(u.xy * (1.0 - lie * 0.6) + b.xy * 0.55, u.z)).xy * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	vec2 fall = at.xz - vec2(0.42, 0.42) / 0.8 * at.y;
	float leaves = texture(grain, fall * 0.026).r * 0.65 + texture(grain, fall * 0.071 + 0.4).g * 0.35;
	ALBEDO = c * mix(1.0, mix(0.26, 1.0, smoothstep(0.42, 0.56, leaves)), dapple);
	ROUGHNESS = mix(rough, over_rough, lie);
	SPECULAR = 0.4;
	AO = lay.b * lay.b;
	AO_LIGHT_AFFECT = 0.35;
}
