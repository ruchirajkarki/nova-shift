shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The shadows on a floor, drawn once and kept until something moves: red for the sun that
// the walls keep off, green for the dim corners at their feet.
const int MOST = 24;
const vec3 KEY = vec3(-0.46, 0.79, 0.41);
uniform vec4 shaded;
uniform vec3 lows[MOST];
uniform vec3 highs[MOST];
// How much of the light each of them keeps off.
uniform float dark[MOST];
uniform int many = 0;

void fragment() {
	vec2 p = shaded.xy + UV * shaded.zw;
	float sun_off = 0.0;
	float corner = 0.0;
	for (int i = 0; i < many; i++) {
		vec3 a = lows[i];
		vec3 b = highs[i];
		// From here towards the sun: where it goes into the box and where it leaves it.
		vec3 t0 = (a - vec3(p.x, 0.5, p.y)) / KEY;
		vec3 t1 = (b - vec3(p.x, 0.5, p.y)) / KEY;
		vec3 near = min(t0, t1);
		vec3 far = max(t0, t1);
		float in_ = max(max(near.x, near.z), near.y);
		float out_ = min(min(far.x, far.z), far.y);
		float soft = 0.10 + 0.11 * max(0.0, in_);
		sun_off = max(sun_off, smoothstep(-soft, soft, out_ - max(in_, 0.0)) * dark[i]);
		vec2 off = max(max(a.xz - p, p - b.xz), 0.0);
		corner = max(corner, exp(-length(off) * 1.9) * smoothstep(1.6, 0.4, a.y) * 0.62 * dark[i]);
	}
	COLOR = vec4(sun_off, corner, 0.0, 1.0);
}
