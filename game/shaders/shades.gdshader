shader_type canvas_item;
render_mode unshaded, blend_disabled;
// The shadows on a floor, drawn once and kept until something moves: red for the sun that
// the walls keep off, green for the dim corners at their feet, blue for where the floor lies.
const int MOST = 24;
const vec3 KEY = vec3(-0.46, 0.79, 0.41);
uniform vec4 shaded;
uniform vec3 lows[MOST];
uniform vec3 highs[MOST];
// How much of the light each of them keeps off.
uniform float dark[MOST];
uniform int many = 0;
// Balls: where, and how large. They throw a round shadow, and dim what is right under them.
const int ORBS = 3;
uniform vec4 orbs[ORBS];
// Where the room's own floor is, left, far, right, near. Outside it is what the room stands on.
uniform vec4 foot = vec4(-1000.0, -1000.0, 1000.0, 1000.0);

float outside(vec2 p, vec4 box) {
	vec2 d = max(box.xy - p, p - box.zw);
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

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
		// What is far above leaves some light, or a ceiling would make black holes.
		float high = mix(1.0, 0.5, smoothstep(3.0, 8.0, in_));
		sun_off = max(sun_off, smoothstep(-soft, soft, out_ - max(in_, 0.0)) * dark[i] * high);
		vec2 off = max(max(a.xz - p, p - b.xz), 0.0);
		corner = max(corner, exp(-length(off) * 1.9) * smoothstep(1.6, 0.4, a.y) * 0.62 * dark[i]);
	}
	for (int i = 0; i < ORBS; i++) {
		vec4 orb = orbs[i];
		if (orb.w > 0.02) {
			vec3 to = orb.xyz - vec3(p.x, 0.5, p.y);
			float along = dot(to, KEY);
			float aside = length(to - KEY * along);
			sun_off = max(sun_off, smoothstep(orb.w * 1.12, orb.w * 0.82, aside) * smoothstep(-0.2, 0.4, along) * 0.92);
			float far = length(to);
			corner = max(corner, min(0.85, max(0.0, to.y) * orb.w * orb.w / (far * far * far) * 0.95));
		}
	}
	float off = outside(p, foot);
	if (off > 0.0) {
		// The edge of the floor is half a cell high.
		sun_off = max(sun_off, smoothstep(0.09, -0.09, outside(p - vec2(0.29, -0.26), foot)));
		corner = max(corner, 0.55 * exp(-off * 2.2));
	}
	COLOR = vec4(sun_off, corner, step(off, 0.0), 1.0);
}
