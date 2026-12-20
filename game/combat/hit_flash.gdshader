shader_type canvas_item;
// Turns a sprite solid white for a moment when it is hit.

uniform bool is_flashing = false;

void fragment() {
	if (is_flashing) {
		COLOR.rgb = vec3(1.0);
	}
}
