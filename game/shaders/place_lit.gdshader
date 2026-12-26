shader_type spatial;
render_mode unshaded, shadows_disabled;
// Walls and columns: their picture has their light in it.
#include "res://shaders/place.gdshaderinc"
uniform sampler2D picture : filter_linear_mipmap, repeat_disable;

void fragment() {
	ALBEDO = seen(baked(texture(picture, UV).rgb));
}
