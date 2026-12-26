shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// A guardian's sight. Where it looks now is a solid red: hard edges, waves running away from
// it, and the floor it falls on dyed. Where it looks next is only drawn out, in broken pale lines.
uniform vec3 tint : source_color = vec3(1.0);
uniform bool later = false;
uniform vec3 size_half = vec3(0.5);
global uniform float clock;
global uniform float hush;
varying vec3 at;
varying vec3 lean;

void vertex() {
	at = VERTEX * size_half * 2.0;
	lean = abs(NORMAL);
	// A hair inside its cells, so that it doesn't fight with the stone for the same points.
	VERTEX = sign(VERTEX) * max(size_half - 0.04, 0.01);
}

void fragment() {
	vec3 in_ = size_half - abs(at);
	// On each face: how far to its nearest edge, and how far along that edge.
	vec2 off = lean.y > 0.5 ? in_.xz : (lean.x > 0.5 ? in_.yz : in_.xy);
	vec2 way = lean.y > 0.5 ? at.zx : (lean.x > 0.5 ? at.zy : at.yx);
	float edge = min(off.x, off.y);
	float along = off.x < off.y ? way.x : way.y;
	// Never thinner than two points, however far away.
	float thin = fwidth(edge);
	float line = 1.0 - smoothstep(0.07, 0.07 + thin, edge - thin);
	// Seen from the side there is no floor, so its whole face is dyed.
	bool ground = lean.y > 0.5 ? at.y < 0.0 : min(size_half.x, size_half.z) < 0.4;
	if (later) {
		float dash = step(0.42, fract(along * 0.8));
		float slant = (at.x + at.y + at.z) * 0.55;
		float hatch = ground ? 1.0 - smoothstep(0.07, 0.09 + fwidth(slant), abs(fract(slant) - 0.5)) : 0.0;
		float mark = max(line * dash, hatch * 0.85);
		// On the floor the dashes stand on something dark, or pale stone would swallow them.
		ALBEDO = mix(vec3(0.02), tint, mark);
		ALPHA = max(mark * 0.95, ground ? 0.42 : 0.0) * (1.0 - hush * 0.5);
	} else {
		float wave = smoothstep(0.55, 1.0, fract(at.x * 0.45 - clock * 0.55));
		float fill = ground ? 0.55 + 0.25 * wave : 0.15 + 0.10 * wave;
		// Up in the air its edges are soft, as light has them. On the floor they are a line.
		float glow = exp(-edge * 3.5) * 0.30;
		ALBEDO = mix(tint, vec3(1.0, 0.62, 0.52), ground ? line * 0.7 : glow);
		ALPHA = (ground ? max(line, fill) : fill + glow) * (1.0 - hush * 0.4);
	}
}
