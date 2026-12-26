shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
// The place behind the room: a picture that was lit the slow way, with Nova's fire laid
// over its rock and the beam of light alive in it.
global uniform vec3 nova_at;
global uniform float nova_glow;
global uniform float clock;
global uniform float hush;
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform float dim = 1.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// It ends in the dark, for whoever holds a phone upright in front of a long room.
	vec3 c = texture(picture, UV).rgb * smoothstep(1.0, 0.9, UV.y);
	float bright = dot(c, vec3(0.3, 0.55, 0.15));
	// The beam comes and goes a little, as if something passed high above it.
	c *= 1.0 + (0.10 * sin(clock * 0.37) + 0.06 * sin(clock * 0.83)) * smoothstep(0.02, 0.2, bright);
	vec2 to = (at.xy - nova_at.xy) * 0.16;
	c += (c * 1.15 + 0.003) * vec3(1.5, 0.5, 0.12) * nova_glow * exp(-dot(to, to));
	vec2 s = SCREEN_UV - 0.5;
	c *= dim * (1.1 - dot(s, s) * 1.7);
	ALBEDO = mix(c, vec3(bright) * vec3(0.8, 0.92, 1.0) * dim, hush * 0.7);
}
