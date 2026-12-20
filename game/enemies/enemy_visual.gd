class_name EnemyVisual
extends Sprite2D
## Shows an enemy's animation frames. Every enemy sheet uses the same rows.
##
## It has no clock of its own: the enemy says how far through a state it is, so
## animations always match attack timing and freeze during hit-stop.

## Rows of the sprite sheet, in order.
enum SheetRow { IDLE, WALK, WINDUP, STRIKE, RECOVER, STAGGER, DEATH }

const FRAME_COUNTS: Dictionary[SheetRow, int] = {
	SheetRow.IDLE: 4,
	SheetRow.WALK: 8,
	SheetRow.WINDUP: 4,
	SheetRow.RECOVER: 4,
	SheetRow.STAGGER: 3,
	SheetRow.DEATH: 5,
}
const IDLE_FRAME_TIME: float = 0.2
const IMMUNE_TINT: Color = Color(1.0, 0.6, 0.5)

## Distance one walk frame covers, so feet do not slide at any speed.
@export var walk_frame_distance: float = 12.0
## Frames in the strike row.
@export var strike_frames: int = 2

var _idle_time: float = 0.0
var _walk_distance: float = 0.0


func show_idle(delta: float) -> void:
	_idle_time += delta
	_show_frame(SheetRow.IDLE, int(_idle_time / IDLE_FRAME_TIME))


func show_walk(distance: float) -> void:
	_walk_distance += distance
	_show_frame(SheetRow.WALK, int(_walk_distance / walk_frame_distance))


## Progress runs from 0.0 at the start of the state to 1.0 at its end.
func show_progress(row: SheetRow, progress: float) -> void:
	var count: int = _get_frame_count(row)
	_show_frame(row, clampi(int(progress * count), 0, count - 1))


func set_status(is_flashing: bool, is_immune: bool) -> void:
	(material as ShaderMaterial).set_shader_parameter("is_flashing", is_flashing)
	self_modulate = IMMUNE_TINT if is_immune and not is_flashing else Color.WHITE


func _get_frame_count(row: SheetRow) -> int:
	return strike_frames if row == SheetRow.STRIKE else FRAME_COUNTS[row]


func _show_frame(row: SheetRow, index: int) -> void:
	frame_coords = Vector2i(index % _get_frame_count(row), row)
	# Keep the slash visible in front of whoever it hits.
	z_index = 1 if row == SheetRow.STRIKE else 0
