// A block whose bevel stays the same at any size. VERTEX holds which corner a point
// belongs to, NORMAL which way it leans from there.
uniform vec3 size_half = vec3(0.5);
uniform float bevel = 0.08;

vec3 block_point(vec3 corner, vec3 lean) {
	float r = min(bevel, min(size_half.x, min(size_half.y, size_half.z)));
	return corner * (size_half - r) + lean * r;
}
