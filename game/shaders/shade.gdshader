shader_type canvas_item;
// Dark enough under the menu's words, and clear over the room.
uniform bool sideways = true;
uniform bool open = false;
uniform float reach = 0.5;

void fragment() {
	float a;
	if (sideways) {
		float x = UV.x / reach;
		a = open ? mix(0.95, 0.35, smoothstep(1.0, 1.5, x)) : 0.86 * (1.0 - smoothstep(0.2, 1.45, x));
	} else if (open) {
		a = 0.9;
	} else {
		a = max(0.72 * (1.0 - smoothstep(0.0, 0.3, UV.y)), 0.9 * smoothstep(0.46, 0.72, UV.y));
	}
	COLOR = vec4(0.043, 0.047, 0.039, a);
}
