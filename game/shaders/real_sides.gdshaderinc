// A surface that repeats, laid on from the side it faces most. A material brings the two
// pictures: `skin` for the colour, `lines` for the bumps and the hollows.
uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D lines : filter_linear_mipmap, repeat_enable;
// Cells that one picture covers.
uniform float across = 2.0;

struct Side {
	vec3 colour;
	vec3 n;
	float ao;
};

Side side_at(vec3 p, vec3 n) {
	vec3 a = abs(n);
	vec3 t = vec3(1.0, 0.0, 0.0);
	vec3 b = vec3(0.0, 1.0, 0.0);
	vec2 uv = vec2(p.x, -p.y);
	if (a.y > max(a.x, a.z)) {
		uv = p.xz;
		b = vec3(0.0, 0.0, -1.0);
	} else if (a.x > a.z) {
		uv = vec2(p.z, -p.y);
		t = vec3(0.0, 0.0, 1.0);
	}
	uv /= across;
	vec3 lay = texture(lines, uv).rgb;
	Side s;
	s.colour = texture(skin, uv).rgb;
	s.ao = lay.b;
#ifdef LITE
	s.n = n;
#else
	vec3 u = unpack(lay);
	s.n = normalize(t * u.x + b * u.y + n * u.z);
#endif
	return s;
}
