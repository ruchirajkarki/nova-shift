// Light for the sculpted look: one low sun, the sky and the canyon thrown back, Nova's own
// fire and the way out. All in one pass, so a phone still draws each point once.
global uniform vec3 nova_at;
global uniform float nova_glow;
global uniform vec4 goal_at;
global uniform vec3 from_above : source_color;
global uniform vec3 from_below : source_color;
global uniform float hush;
global uniform float nova_shade;
// What stands all round the room, for everything that mirrors it.
global uniform sampler2D around : source_color, filter_linear_mipmap, repeat_enable;
global uniform vec3 sun : source_color;

const vec3 KEY = vec3(-0.46, 0.79, 0.41);

vec3 unpack(vec3 lines) {
	vec2 n = lines.xy * 2.0 - 1.0;
	return vec3(n, sqrt(max(0.0, 1.0 - dot(n, n))));
}

float shine(vec3 n, vec3 v, vec3 l, float rough) {
	vec3 h = normalize(v + l);
	float a = rough * rough;
	float d = max(0.0, dot(n, h));
	d = d * d * (a * a - 1.0) + 1.0;
	return a * a / (3.14 * d * d) * max(0.0, dot(n, l)) / (4.0 * mix(1.0, dot(l, h) * dot(l, h), 1.0 - a) * (rough + 0.5));
}

vec3 mirror(vec3 v, vec3 n, float rough) {
	vec3 r = reflect(-v, n);
	vec2 at = vec2(atan(r.x, -r.z) * 0.15915 + 0.5, acos(clamp(r.y, -1.0, 1.0)) * 0.3183);
	return textureLod(around, at, rough * 6.0).rgb;
}

// Nova is a tall round thing in the way of the sun.
float shadow(vec3 p, vec3 n) {
	vec3 to = nova_at - p;
	float along = dot(to, KEY);
	vec3 off = to - KEY * along;
	off.y -= clamp(off.y, -0.7, 0.7);
	float d = length(off);
	return 1.0 - nova_shade * smoothstep(1.0 + along * 0.05, 0.35, d) * smoothstep(0.1, 0.9, along) * 0.8;
}

// `shade` is how much of the sun is kept off by something else than Nova.
vec3 lit_under(float shade, vec3 colour, vec3 p, vec3 n, vec3 v, float rough, float metal, float ao, float own) {
	vec3 body = colour * (1.0 - metal);
	float dark = (own > 0.5 ? 1.0 : shadow(p, n)) * (1.0 - shade);
	vec3 light = mix(from_below * 0.75, from_above * vec3(0.13, 0.17, 0.21), n.y * 0.5 + 0.5) * ao;
	light += sun * max(0.0, dot(n, KEY)) * dark * mix(ao, 1.0, 0.45) * 1.35;

	const vec3 EMBER = vec3(1.0, 0.36, 0.085);
	vec3 to = nova_at - p;
	float d = dot(to, to);
	vec3 l = to * inversesqrt(d + 0.001);
	float fire = own > 0.5 ? 0.0 : nova_glow * 7.0 / (2.6 + d * 1.1);
	light += EMBER * max(0.0, dot(n, l) * 0.8 + 0.2) * fire * mix(ao, 1.0, 0.3);

	vec3 out_to = goal_at.xyz - p;
	float far = dot(out_to, out_to);
	light += vec3(0.28, 0.95, 0.62) * (max(0.0, dot(n, out_to) * inversesqrt(far + 0.001) * 0.8 + 0.2)
		* goal_at.w * 5.0 / (1.6 + far) * ao);

	vec3 c = body * light;
#ifdef LITE
	c += colour * light * metal * 0.7;
#else
	// Dry stone mirrors nothing that anyone could see.
	if (rough < 0.8) {
		vec3 f0 = mix(vec3(0.04), colour, metal);
		c += f0 * sun * shine(n, v, KEY, rough) * dark * 5.0;
		c += f0 * EMBER * shine(n, v, l, max(rough, 0.32)) * fire * 3.0;
		float edge = pow(1.0 - max(0.0, dot(n, v)), 5.0);
		c += mirror(v, n, rough) * mix(f0, vec3(1.0), edge * (1.0 - rough) * 0.8) * ao;
	}
#endif
	return mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.84, 0.95, 1.0), hush * 0.75);
}

vec3 lit(vec3 colour, vec3 p, vec3 n, vec3 v, float rough, float metal, float ao, float own) {
	return lit_under(0.0, colour, p, n, v, rough, metal, ao, own);
}
