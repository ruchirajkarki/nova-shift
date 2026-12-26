shader_type spatial;
render_mode cull_back, shadows_disabled;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float fade = 1.0;
global uniform float clock;
varying vec3 body;
void vertex() { body = VERTEX; }
void fragment() {
	float rim = pow(1.0 - max(0.0, dot(NORMAL, VIEW)), 3.0);
	vec3 behind = textureLod(screen, SCREEN_UV - NORMAL.xy * 0.05, 1.5).rgb;
	float core = exp(-dot(body, body) * 2.2) * (0.85 + 0.15 * sin(clock * 1.8));
	ALBEDO = vec3(0.01, 0.12, 0.07); ROUGHNESS = 0.10; SPECULAR = 0.28;
	float cut = pow(abs(dot(NORMAL, normalize(vec3(-0.55, 0.35, 0.75)))), 3.0);
	float inner = pow(abs(dot(NORMAL, normalize(vec3(0.6, -0.45, 0.65)))), 6.0);
	behind = min(behind, vec3(0.5));
	// Its far facets, seen through the near ones.
	vec3 into = normalize(refract(-VIEW, NORMAL, 0.63) + body * 0.55);
	vec3 far = floor(into * vec3(3.0, 4.0, 3.0) + 0.5);
	float glint = fract(sin(dot(far, vec3(12.98, 78.23, 37.72))) * 43758.5);
	inner = mix(inner, glint * glint * 1.5, 0.65); cut *= 0.35 + 0.9 * glint;
	EMISSION = behind * mix(vec3(0.0, 0.10, 0.045), vec3(0.03, 0.62, 0.30), cut) * (1.0 - rim) + vec3(0.10, 0.75, 0.42) * inner * 0.45 + vec3(0.02, 0.50, 0.26) * core * (0.25 + 0.75 * pow(abs(dot(NORMAL, normalize(vec3(0.4, 0.5, 0.75)))), 2.0));
	ALPHA = 1.0;
}
