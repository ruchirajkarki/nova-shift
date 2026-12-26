shader_type spatial;
render_mode cull_back, depth_draw_never, specular_schlick_ggx;
// A thick pane: what is behind it bends, its edges are green, its face mirrors the place.
#include "res://shaders/block.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
global uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(0.80, 0.93, 0.89);
varying vec3 local; varying vec3 lean; varying vec3 at;
void vertex() { VERTEX = block_point(VERTEX, NORMAL); local = VERTEX; lean = NORMAL; at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 a = abs(lean); vec3 in_ = size_half - abs(local);
	float edge = a.y > 0.6 ? min(in_.x, in_.z) : (a.x > 0.6 ? min(in_.y, in_.z) : min(in_.x, in_.y));
	vec2 g = a.y > 0.6 ? at.xz : (a.x > 0.6 ? at.zy : at.xy);
	vec2 w = textureLod(grain, g * 0.03, 5.0).rg - 0.5;
	float rim = pow(1.0 - max(0.0, dot(NORMAL, VIEW)), 4.0);
	float band = exp(-edge * 7.0);
	vec3 behind = textureLod(screen, clamp(SCREEN_UV + w * 0.022 + NORMAL.xy * 0.006, vec2(0.004), vec2(0.996)), 0.6).rgb;
	float dirt = clamp(texture(grain, g * 0.09).r * 0.9 + 0.1 - 0.07 * at.y, 0.0, 1.0);
	ALBEDO = vec3(0.6) * (dirt * 0.10 + band * 0.10);
	EMISSION = behind * mix(tint, vec3(0.30, 0.62, 0.52), band * 0.75) * (1.0 - rim * 0.7) * (1.0 - dirt * 0.12);
	ROUGHNESS = 0.05 + dirt * 0.25; SPECULAR = 0.6; METALLIC = 0.0;
	ALPHA = 1.0;
}
