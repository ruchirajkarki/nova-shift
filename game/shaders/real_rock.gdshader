shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Raw rock: what hangs under a floor, and the pieces adrift around it. The further away, the
// more of the air is in front of it.
#include "res://shaders/real.gdshaderinc"
#include "res://shaders/real_sides.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 air : source_color = vec3(0.0);
uniform float haze = 0.0;
varying vec3 at;
varying vec3 lean;
varying float deep;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lean = MODEL_NORMAL_MATRIX * NORMAL;
	deep = COLOR.r;
}

void fragment() {
	Side s = side_at(at, normalize(lean));
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 c = lit(s.colour * tint, at, s.n, v, 0.9, 0.0, s.ao, 0.0) * (1.0 - deep * 0.55);
	ALBEDO = mix(c, air, haze * smoothstep(20.0, 160.0, -VERTEX.z));
}
