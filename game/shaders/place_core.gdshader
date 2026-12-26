shader_type spatial;
// What fills the joints between the stones.
#include "res://shaders/block.gdshaderinc"
uniform sampler2D over : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 over_tint = vec3(1.0);
uniform float over_across = 3.0;
varying vec3 at; varying vec3 lean;
void vertex() { VERTEX = block_point(VERTEX, NORMAL); at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lean = NORMAL; }
void fragment() {
	vec3 a = abs(lean); vec2 g = a.y > max(a.x, a.z) ? at.xz : (a.x > a.z ? at.zy : at.xy);
	ALBEDO = texture(over, g / over_across).rgb * over_tint * 0.55; ROUGHNESS = 0.95; SPECULAR = 0.2;
}
