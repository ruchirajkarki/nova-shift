shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// The sky over a place, with a few high clouds.
#include "res://shaders/place.gdshaderinc"
global uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 top : source_color = vec3(0.24, 0.45, 0.78);
uniform vec3 low : source_color = vec3(0.86, 0.90, 0.93);
uniform vec3 cloud : source_color = vec3(1.0, 0.97, 0.92);
varying vec3 to;

void vertex() {
	to = VERTEX;
}

void fragment() {
	vec3 d = normalize(to);
	float up = max(0.0, d.y);
	vec3 c = mix(low, top, 1.0 - exp(-up * 3.2));
#ifndef LITE
	vec2 high = d.xz / (up + 0.22);
	float thick = textureLod(grain, high * 0.055, 0.0).r * 0.65 + textureLod(grain, high * vec2(0.19, 0.13) + 0.3, 0.0).g * 0.35;
	c = mix(c, cloud, smoothstep(0.50, 0.72, thick) * smoothstep(0.02, 0.25, up) * 0.8);
#endif
	ALBEDO = seen(c);
}
