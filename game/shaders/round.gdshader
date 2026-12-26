shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// The place all round the room: a picture that was lit the slow way, from 72 degrees down
// to 24 up. It is far off, so it is a little out of focus.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform float dim = 1.0;
// How much of the way round it goes, in degrees. In its middle is what lies straight ahead.
uniform float wide = 360.0;
global uniform float hush;
varying vec3 to;

void vertex() {
	to = VERTEX;
}

void fragment() {
	vec3 d = normalize(to);
	float up = asin(clamp(d.y, -1.0, 1.0)) * 57.29578;
	vec2 at = vec2(atan(d.x, -d.z) * 57.29578 / wide + 0.5, clamp((24.0 - up) / 96.0, 0.002, 0.998));
	vec3 c = textureLod(picture, at, 0.0).rgb;
	vec2 s = SCREEN_UV - 0.5;
	c *= dim * (1.08 - dot(s, s) * 1.3);
	ALBEDO = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.8, 0.92, 1.0), hush * 0.7);
}
