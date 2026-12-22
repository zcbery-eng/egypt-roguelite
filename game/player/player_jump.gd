class_name PlayerJump
extends Node
## Settings and timing for jumping and falling.
##
## Jumps are tuned by height and timing; gravity and launch speed are derived
## from those values. Player decides when a jump happens.

@export_group("Jump")
## Approximate height of a fully held jump.
@export var jump_height: float = 220.0
@export_range(0.05, 2.0, 0.01) var time_to_peak: float = 0.38
## Time to fall from the peak back to the starting height.
@export_range(0.05, 2.0, 0.01) var time_to_fall: float = 0.32
## Extra gravity while rising with jump released. Higher makes taps shorter.
@export var jump_release_gravity_multiplier: float = 3.0
@export var max_fall_speed: float = 1600.0

@export_group("Jump Forgiveness")
## How long after leaving a ledge a jump still works.
@export_range(0.0, 0.5, 0.01) var coyote_time: float = 0.1
## How long before landing a jump press is remembered.
@export_range(0.0, 0.5, 0.01) var jump_buffer_time: float = 0.1

## The water the player is in, or null. Its settings replace the ones above.
var water: Water

var _coyote_timer: float = 0.0
var _buffer_timer: float = 0.0
## Rising from a bounce, whose height does not depend on holding jump.
var _is_bouncing: bool = false


func update_input(delta: float, is_grounded: bool) -> void:
	if is_grounded:
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		_buffer_timer = jump_buffer_time
	else:
		_buffer_timer = maxf(_buffer_timer - delta, 0.0)


func wants_jump() -> bool:
	return Input.is_action_just_pressed("jump") or _buffer_timer > 0.0


func can_jump(is_grounded: bool) -> bool:
	return is_grounded or _coyote_timer > 0.0


func get_jump_velocity() -> float:
	if water != null:
		return -2.0 * water.jump_height / water.time_to_peak
	return -2.0 * jump_height / time_to_peak


## Starts a bounce of a fixed height. Returns its vertical velocity.
func start_bounce(height: float) -> float:
	_is_bouncing = true
	_coyote_timer = 0.0
	return -sqrt(2.0 * _get_rise_gravity() * height)


## Vertical velocity after gravity. Without control, holding jump has no effect.
func apply_gravity(vertical_velocity: float, has_control: bool, delta: float) -> float:
	var gravity: float = _get_fall_gravity()
	if vertical_velocity >= 0.0:
		_is_bouncing = false
	else:
		gravity = _get_rise_gravity()
		if has_control and not _is_bouncing and not Input.is_action_pressed("jump"):
			gravity *= jump_release_gravity_multiplier
	if water != null and vertical_velocity > water.max_fall_speed:
		return move_toward(vertical_velocity, water.max_fall_speed, water.drag * delta)
	var limit: float = water.max_fall_speed if water != null else max_fall_speed
	return minf(vertical_velocity + gravity * delta, limit)


## Forgets a remembered press and ledge, so one press never does two things.
func clear() -> void:
	_buffer_timer = 0.0
	_is_bouncing = false
	clear_coyote()


func clear_coyote() -> void:
	_coyote_timer = 0.0


func _get_fall_gravity() -> float:
	if water != null:
		return 2.0 * water.jump_height / (water.time_to_fall * water.time_to_fall)
	return 2.0 * jump_height / (time_to_fall * time_to_fall)


func _get_rise_gravity() -> float:
	if water != null:
		return 2.0 * water.jump_height / (water.time_to_peak * water.time_to_peak)
	return 2.0 * jump_height / (time_to_peak * time_to_peak)
