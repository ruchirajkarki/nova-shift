#include "res://shaders/place.gdshaderinc"
uniform sampler2D tile : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D light : filter_linear, repeat_disable;
// How much of the ground each of the two covers.
uniform float tile_wide = 16.0;
uniform float light_wide = 96.0;
// Raised edges are plain, in this colour.
uniform vec3 edge : source_color = vec3(0.80, 0.77, 0.73);
varying vec3 at;
varying vec2 on_tile;
varying vec2 on_light;

vec3 tiled() {
	return mix(texture(tile, on_tile).rgb, edge, step(0.03, at.y));
}
