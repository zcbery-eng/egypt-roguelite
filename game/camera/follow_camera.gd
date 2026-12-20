class_name FollowCamera
extends Camera2D
## Follows its parent and shakes when the player lands or takes a hit.

const SHAKE_TIME: float = 0.2

## Multiplies all screen shake. Zero turns it off.
@export_range(0.0, 2.0, 0.05) var shake_scale: float = 1.0

var _shake_strength: float = 0.0
var _shake_timer: float = 0.0


func _ready() -> void:
	var player := get_parent() as Player
	if player == null:
		return
	player.hit_landed.connect(_on_hit)
	player.hit_taken.connect(_on_hit)


func _physics_process(delta: float) -> void:
	_shake_timer = maxf(_shake_timer - delta, 0.0)
	offset = Vector2.from_angle(randf() * TAU) * _get_current_shake()


## Limits the view to an area and jumps straight to the player.
func show_area(area: Rect2i) -> void:
	limit_left = area.position.x
	limit_top = area.position.y
	limit_right = area.end.x
	limit_bottom = area.end.y
	align()
	reset_smoothing()


## Strength is the largest offset in pixels. A weaker shake never replaces a stronger one.
func shake(strength: float) -> void:
	var scaled_strength: float = strength * shake_scale
	if scaled_strength <= _get_current_shake():
		return
	_shake_strength = scaled_strength
	_shake_timer = SHAKE_TIME


func _get_current_shake() -> float:
	return _shake_strength * _shake_timer / SHAKE_TIME


func _on_hit(attack: AttackData) -> void:
	shake(attack.screen_shake)
