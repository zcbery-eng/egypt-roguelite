shader_type canvas_item;
// Runs sand along the path drawn in the sprite's texture, one whole art pixel at
// a time. Red is the strand and green how far along it a pixel lies. See oasis.js.

uniform sampler2D sand : filter_nearest;
// In art pixels per second, in free fall.
uniform float speed = 70.0;

void fragment() {
	ivec2 cell = ivec2(UV / TEXTURE_PIXEL_SIZE);
	vec4 path = texelFetch(TEXTURE, cell, 0);
	int height = textureSize(sand, 0).y;
	int strand = int(path.r * 255.0 + 0.5);
	int along = int(path.g * 255.0 + 0.5);
	int row = (along - int(TIME * speed) % height + height) % height;
	vec4 grain = texelFetch(sand, ivec2(strand, row), 0);
	COLOR = vec4(grain.rgb, grain.a * path.a);
}
