shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Small and leafy things, with their colour and their light in every point.
#include "res://shaders/place.gdshaderinc"

void vertex() {
	COLOR.rgb = baked(COLOR.rgb);
}

void fragment() {
	ALBEDO = seen(COLOR.rgb);
}
