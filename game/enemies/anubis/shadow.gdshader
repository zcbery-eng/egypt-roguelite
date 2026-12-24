shader_type canvas_item;
// Turns the sprite into a violet shadow. Only what glows red, his warning, keeps its color.

uniform vec4 dark : source_color = vec4(0.16, 0.1, 0.3, 0.85);
uniform vec4 light : source_color = vec4(0.62, 0.45, 0.95, 0.85);

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	float brightness = dot(pixel.rgb, vec3(0.3, 0.6, 0.1));
	float redness = step(0.35, pixel.r - pixel.b) * step(pixel.g, pixel.r * 0.66);
	vec4 shade = mix(dark, light, smoothstep(0.1, 0.8, brightness));
	COLOR = vec4(mix(shade.rgb, pixel.rgb, redness), pixel.a * shade.a) * COLOR.a;
}
