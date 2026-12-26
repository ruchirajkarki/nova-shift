shader_type spatial;
render_mode unshaded, shadows_disabled;
// The part of a place's floor that the room stands on, with the shadows of the room on it and
// what Nova and the way out throw on it.
#include "res://shaders/place_ground.gdshaderinc"
// The light where the sun doesn't come.
uniform vec3 shaded_light = vec3(0.17, 0.20, 0.27);
// Red for the sun that the room keeps off, green for the dim corner at its foot,
// blue for what lies under it and only shows between its stones.
uniform sampler2D shade : filter_linear, repeat_disable, hint_default_black;
uniform vec4 shaded = vec4(0.0, 0.0, 1.0, 1.0);
varying vec2 on_shade;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	on_tile = VERTEX.xz / tile_wide;
	on_light = VERTEX.xz / light_wide + 0.5;
	on_shade = (at.xz - shaded.xy) / shaded.zw;
}

void fragment() {
	const vec3 UP = vec3(0.0, 1.0, 0.0);
	vec3 there = baked(texture(light, on_light).rgb);
	vec3 off = texture(shade, on_shade).rgb;
	off.r = max(off.r, 1.0 - shadow(at, UP));
	there = mix(there, min(there, shaded_light), off.r) * (1.0 - off.g) * (1.0 - off.b * 0.9);
#ifndef LITE
	vec3 to = nova_at - at;
	there += vec3(1.0, 0.36, 0.085) * (nova_glow * 3.2 / (2.6 + dot(to, to) * 1.1));
	vec3 out_to = goal_at.xyz - at;
	there += vec3(0.28, 0.95, 0.62) * (goal_at.w * 2.4 / (1.6 + dot(out_to, out_to)));
#endif
	vec3 c = texture(tile, on_tile).rgb * there;
#ifdef FULL
	// Polished: at a slant the place stands in it.
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	c += mirror(v, UP, 0.35) * 4.0 * (0.03 + 0.5 * pow(1.0 - v.y, 5.0)) * (1.0 - off.r * 0.5);
#endif
	ALBEDO = seen(c);
}
