extends SceneTree
# Renders the SVG line work at 4x and adds brush texture, for the HD samples.
# Usage: godot --headless --script paint_hd.gd -- <source folder> <output folder>
const SCALE: float = 4.0

func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for file: String in ["warrior_hd", "block_hd"]:
		var source := Image.new()
		source.load_svg_from_string(FileAccess.get_file_as_string("%s/%s.svg" % [args[0], file]), SCALE)
		source.convert(Image.FORMAT_RGBA8)
		_paint(source, file.begins_with("block")).save_png("%s/%s.png" % [args[1], file])
	quit()

func _paint(source: Image, is_tile: bool) -> Image:
	var wobble := FastNoiseLite.new()
	wobble.frequency = 0.035
	var brush := FastNoiseLite.new()
	brush.seed = 5
	brush.frequency = 0.02
	brush.fractal_octaves = 4
	var blotch := FastNoiseLite.new()
	blotch.seed = 9
	blotch.frequency = 0.012
	var size: Vector2i = source.get_size()
	var result := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			# Uneven edges, as if laid down by hand. Tiles keep clean borders.
			var edge: float = 1.0
			if is_tile: edge = clampf(minf(minf(x, size.x - x), minf(y, size.y - y)) / 24.0, 0.0, 1.0)
			var dx: float = wobble.get_noise_2d(x, y) * 7.0 * edge
			var dy: float = wobble.get_noise_2d(x + 900, y + 300) * 7.0 * edge
			var c: Color = source.get_pixel(clampi(roundi(x + dx), 0, size.x - 1), clampi(roundi(y + dy), 0, size.y - 1))
			if c.a > 0.0:
				# Long diagonal strokes plus larger warm and cool patches
				var stroke: float = brush.get_noise_2d((x + y) * 0.45, (y - x) * 2.6)
				var patch: float = blotch.get_noise_2d(x, y)
				var light: float = 1.0 + stroke * 0.3 + patch * 0.12
				c = Color(c.r * light * (1.0 + patch * 0.07), c.g * light, c.b * light * (1.0 - patch * 0.1), c.a)
			result.set_pixel(x, y, c.clamp())
	return result
