shader_type canvas_item;
// Sways a plant from its root, in whole art pixels. Its texture needs a few empty
// columns at the sides.

uniform float reach = 2.0;
uniform float speed = 0.9;

varying flat float phase;

void vertex() {
	// Neighbors sway out of step.
	phase = MODEL_MATRIX[3].x * 0.01;
}

void fragment() {
	float height = 1.0 - UV.y;
	float wind = sin(TIME * speed + phase - height * 1.2) + 0.4 * sin(TIME * speed * 2.7 + phase * 1.7);
	float shift = round(wind * reach * height * height);
	COLOR = texture(TEXTURE, UV - vec2(shift * TEXTURE_PIXEL_SIZE.x, 0.0));
}
