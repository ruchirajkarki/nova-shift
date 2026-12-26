shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled;
// The soft shadow a box leaves on the floor, worked out instead of drawn from a lamp.
uniform vec2 size_half = vec2(0.5);
uniform float soft = 0.9;
uniform float dark = 0.6;
// The floor it falls on: from x, from z, to x, to z.
uniform vec4 ground = vec4(-999.0, -999.0, 999.0, 999.0);
varying vec2 at;
varying vec2 place;

void vertex() {
	VERTEX.xz *= (size_half + soft) * 2.0;
	at = VERTEX.xz;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 q = abs(at) - size_half + soft * 0.55;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
	float k = 1.0 - smoothstep(-soft * 0.35, soft, d);
	ALBEDO = vec3(0.004, 0.008, 0.012);
	vec2 on = step(ground.xy, place) * step(place, ground.zw);
	ALPHA = k * k * dark * on.x * on.y;
}
