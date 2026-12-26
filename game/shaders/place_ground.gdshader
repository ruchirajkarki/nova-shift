shader_type spatial;
render_mode unshaded, shadows_disabled;
// The ground of a place, further off: a tile that repeats, in the light that falls there.
#include "res://shaders/place_ground.gdshaderinc"

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	on_tile = VERTEX.xz / tile_wide;
	on_light = VERTEX.xz / light_wide + 0.5;
}

void fragment() {
	ALBEDO = seen(tiled() * baked(texture(light, on_light).rgb));
}
