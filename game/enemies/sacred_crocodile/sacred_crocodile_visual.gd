class_name SacredCrocodileVisual
extends Sprite2D
## Shows the sacred crocodile's animations.

## Row and frame count of each animation. The sheet faces right.
const ANIMATIONS: Dictionary[StringName, Vector2i] = {
	&"sleep": Vector2i(0, 4), &"idle": Vector2i(1, 4), &"walk": Vector2i(2, 8),
	&"bite_windup": Vector2i(3, 3), &"bite": Vector2i(4, 3), &"tail_windup": Vector2i(5, 3),
	&"tail": Vector2i(6, 3), &"charge_windup": Vector2i(7, 3), &"charge": Vector2i(8, 6),
	&"dazed": Vector2i(9, 4), &"leap_windup": Vector2i(10, 3), &"leap": Vector2i(11, 3),
	&"fall": Vector2i(12, 4), &"swim": Vector2i(13, 6), &"surge": Vector2i(14, 4),
	&"recover": Vector2i(15, 4), &"roar": Vector2i(16, 4), &"death": Vector2i(17, 5),
}


## Loops through the frames.
func show_frame(animation: StringName, index: int) -> void:
	var row: Vector2i = ANIMATIONS[animation]
	frame_coords = Vector2i(index % row.y, row.x)


## Plays once. Progress runs from 0 to 1.
func show_progress(animation: StringName, progress: float) -> void:
	var count: int = ANIMATIONS[animation].y
	show_frame(animation, clampi(int(progress * count), 0, count - 1))
