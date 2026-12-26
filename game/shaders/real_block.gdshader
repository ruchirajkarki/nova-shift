shader_type spatial;
render_mode unshaded, shadows_disabled;
// A solid block of one stuff: sawn stone, where a room cuts through a wall, or iron.
#include "res://shaders/block.gdshaderinc"
#include "res://shaders/real.gdshaderinc"
#include "res://shaders/real_sides.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.0);
uniform float rough = 0.85;
uniform float metal = 0.0;
// Light in the seams, for a gate that wakes.
uniform vec3 seam : source_color = vec3(0.0);
// 1 to move the pattern along with the block, 0 to leave it where the room is.
uniform float own = 0.0;
varying vec3 at;
varying vec3 local;
varying vec3 lean;

void vertex() {
	VERTEX = block_point(VERTEX, NORMAL);
	local = VERTEX;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lean = NORMAL;
}

void fragment() {
	vec3 n = normalize(lean);
	Side s = side_at(mix(at + 0.5, local - size_half, own), n);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 c = lit(s.colour * tint, at, s.n, v, rough, metal, s.ao, 0.0);
	ALBEDO = c + seam * pow(1.0 - s.ao, 1.5) * (1.0 - hush * 0.7);
}
