class_name UndeadWarriorVisual
extends Sprite2D
## Shows the warrior's animation frames.
##
## It has no clock of its own: the warrior says how far through a state it is, so
## animations always match attack timing and freeze during hit-stop.

## Rows of the sprite sheet, in order.
enum SheetRow { IDLE, WALK, WINDUP, STRIKE, RECOVER, STAGGER, DEATH }

const FRAME_COUNTS: Dictionary[SheetRow, int] = {
	SheetRow.IDLE: 4,
	SheetRow.WALK: 8,
	SheetRow.WINDUP: 4,
	SheetRow.STRIKE: 2,
	SheetRow.RECOVER: 4,
	SheetRow.STAGGER: 3,
	SheetRow.DEATH: 5,
}
const IDLE_FRAME_TIME: float = 0.2
## Distance one walk frame covers, so feet do not slide at any speed.
const WALK_FRAME_DISTANCE: float = 12.0
const IMMUNE_TINT: Color = Color(1.0, 0.6, 0.5)

var _idle_time: float = 0.0
var _walk_distance: float = 0.0


func show_idle(delta: float) -> void:
	_idle_time += delta
	_show_frame(SheetRow.IDLE, int(_idle_time / IDLE_FRAME_TIME))


func show_walk(distance: float) -> void:
	_walk_distance += distance
	_show_frame(SheetRow.WALK, int(_walk_distance / WALK_FRAME_DISTANCE))


## Progress runs from 0.0 at the start of the state to 1.0 at its end.
func show_progress(row: SheetRow, progress: float) -> void:
	var last_frame: int = FRAME_COUNTS[row] - 1
	_show_frame(row, clampi(int(progress * FRAME_COUNTS[row]), 0, last_frame))


func set_status(is_flashing: bool, is_immune: bool) -> void:
	(material as ShaderMaterial).set_shader_parameter("is_flashing", is_flashing)
	self_modulate = IMMUNE_TINT if is_immune and not is_flashing else Color.WHITE


func _show_frame(row: SheetRow, index: int) -> void:
	frame_coords = Vector2i(index % FRAME_COUNTS[row], row)
	# Keep the slash visible in front of whoever it hits.
	z_index = 1 if row == SheetRow.STRIKE else 0
