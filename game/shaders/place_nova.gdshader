shader_type spatial;
render_mode cull_back;
// Nova as an animal would be: damp skin with grain in it, light that goes a little way in.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D lines : filter_linear_mipmap_anisotropic;
uniform float fire = 1.0;
uniform float own = 1.0;
global uniform float clock;
global uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 body;
void vertex() { body = VERTEX; }
vec2 cells(vec3 p) {
	// Small scales, all over, whichever way the skin runs.
	vec3 i = floor(p); vec3 f = fract(p); float d1 = 9.0; float d2 = 9.0;
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 o = vec3(float(x), float(y), float(z)); vec3 h = i + o;
		vec3 r = fract(sin(vec3(dot(h, vec3(127.1, 311.7, 74.7)), dot(h, vec3(269.5, 183.3, 246.1)), dot(h, vec3(113.5, 271.9, 124.6)))) * 43758.5453);
		float d = length(o + r * 0.8 - f); if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d;
	}
	return vec2(d1, d2 - d1);
}
void fragment() {
	vec4 t = texture(skin, UV);
	vec3 lay = texture(lines, UV).rgb;
	vec3 u = vec3(lay.xy * 2.0 - 1.0, 0.0); u.z = sqrt(max(0.05, 1.0 - dot(u.xy, u.xy)));
	const float FINE = 15.0;
	vec2 c0 = cells(body * FINE);
	float seam = smoothstep(0.02, 0.24, c0.y);
	// The lean of the scales, from how their height changes across the picture.
	float high = seam * 0.6 - c0.x * 0.5;
	vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx); float det = dot(dx, r1);
	vec3 slope = sign(det) * (dFdx(high) * r1 + dFdy(high) * r2);
	vec3 n = normalize(TANGENT * u.x + BINORMAL * u.y + NORMAL * u.z);
	float tiny = smoothstep(0.55, 0.15, length(fwidth(body)) * FINE);
	n = normalize(abs(det) * n - slope * 0.022 * tiny);
	float coal = 1.0 - smoothstep(0.02, 0.16, t.r);
	// Black blotches with soft edges over orange, few on his face and front, as on a fire salamander.
	float spots = texture(grain, body.xy * vec2(0.17, 0.13) + body.z * 0.11).r * 0.62 + texture(grain, body.zy * 0.43 + body.x * 0.2).g * 0.38;
	float back = smoothstep(0.35, -0.35, body.z);
	float dark = smoothstep(0.47, 0.54, spots * 0.72 + back * 0.17 + 0.10 * (1.0 - lay.b)) * (0.35 + 0.65 * back);
	float front = smoothstep(0.42, 0.12, length((body.xy - vec2(0.0, -0.55)) * vec2(1.0, 0.7))) * step(0.0, body.z);
	vec3 c = mix(vec3(0.60, 0.150, 0.022), vec3(0.72, 0.38, 0.13), front) * (0.55 + 0.75 * dot(t.rgb, vec3(0.8, 0.5, 0.2)));
	c = mix(c, vec3(0.020, 0.014, 0.013), max(dark, coal * 0.85));
	c *= mix(1.0, 0.70 + 0.30 * seam, tiny);
	NORMAL = n;
	ALBEDO = c * own;
	ROUGHNESS = 0.30 + 0.16 * texture(grain, body.xy * 1.3).b + 0.10 * (1.0 - seam);
	SPECULAR = 0.5;
	BACKLIGHT = c * vec3(0.5, 0.2, 0.1);
	AO = lay.b;
	AO_LIGHT_AFFECT = 0.4;
	float breath = 0.85 + 0.15 * sin(clock * 2.1);
	EMISSION = (vec3(1.0, 0.22, 0.03) * t.a * 1.2 + vec3(1.0, 0.55, 0.18) * t.a * t.a) * breath * fire;
}
