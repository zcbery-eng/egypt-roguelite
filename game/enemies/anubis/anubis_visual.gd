class_name AnubisVisual
extends Sprite2D
## Shows Anubis's animations, for him and for his shadow.

## Row and frame count of each animation. The sheet faces right.
const ANIMATIONS: Dictionary[StringName, Vector2i] = {
	&"idle": Vector2i(0, 4), &"walk": Vector2i(1, 6), &"sweep_windup": Vector2i(2, 3),
	&"sweep": Vector2i(3, 2), &"back_windup": Vector2i(4, 2), &"back_sweep": Vector2i(5, 2),
	&"thrust_windup": Vector2i(6, 3), &"thrust": Vector2i(7, 2), &"hang": Vector2i(8, 2),
	&"plunge": Vector2i(9, 2), &"stuck": Vector2i(10, 3), &"recover": Vector2i(11, 3),
	&"judge": Vector2i(12, 3), &"yield": Vector2i(13, 3),
}
## How far his body is drawn from the middle of a frame.
const BODY_OFFSET: float = -30.0


func face(direction: float) -> void:
	flip_h = direction < 0.0
	position.x = -BODY_OFFSET * direction


## Loops through the frames.
func show_frame(animation: StringName, index: int) -> void:
	var row: Vector2i = ANIMATIONS[animation]
	frame_coords = Vector2i(index % row.y, row.x)


## Plays once. Progress runs from 0 to 1.
func show_progress(animation: StringName, progress: float) -> void:
	var count: int = ANIMATIONS[animation].y
	show_frame(animation, clampi(int(progress * count), 0, count - 1))
