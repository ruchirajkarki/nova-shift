// A real place round the room. The sun, the sky and every shadow in it were worked out once,
// the slow way (tools/places), so here a point is no more than a look at a picture.
#include "res://shaders/real.gdshaderinc"
// Less than 1 where only the Line is left: what stands round it steps back.
global uniform float dim;

// Light and lit things are kept as the root of a share of 2.5, to have more than white. Then
// the eye gets used to it: a place in full sun is no brighter than the room in it.
const float MOST = 2.5 * 0.70;

vec3 baked(vec3 kept) {
	return kept * kept * MOST;
}

vec3 seen(vec3 c) {
	return mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.84, 0.95, 1.0), hush * 0.7) * dim;
}
