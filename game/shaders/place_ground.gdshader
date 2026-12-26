shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
// A real place: a picture lit the slow way, laid over its own shape. The game adds the
// shade of whatever stands in it.
uniform sampler2D plate : filter_linear_mipmap;
uniform float gain = 1.0;
uniform vec3 shade = vec3(0.4);
uniform vec4 room = vec4(-0.5, -0.5, 18.5, 12.5);
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec3 c = pow(texture(plate, UV).rgb, vec3(2.6)) * 8.0 * gain;
	vec2 d = max(max(room.xy - at.xz, at.xz - room.zw), 0.0);
	float near = exp(-length(d) * 1.5) * smoothstep(1.2, 0.2, at.y);
	ALBEDO = c * (1.0 - 0.5 * near);
}
void light() {
	DIFFUSE_LIGHT += mix(shade, vec3(1.0), ATTENUATION) ;
}
