class_name PlayerDodge
extends Node
## Settings and timing for the ground dodge, the air dash and the dodge jump.
##
## Player decides when one may start and how the player moves during it.

@export_group("Dodge")
@export var dodge_distance: float = 260.0
@export_range(0.05, 1.0, 0.01) var dodge_duration: float = 0.25
## Delay after a dodge or air dash ends before another can start.
@export_range(0.0, 2.0, 0.01) var dodge_cooldown: float = 0.3
## How long a dodge press is remembered while landing or on cooldown.
@export_range(0.0, 0.5, 0.01) var dodge_buffer_time: float = 0.1
## Protection from the start of a dodge. Shorter than the dodge, so it ends exposed.
@export_range(0.0, 1.0, 0.01) var dodge_invulnerability: float = 0.2

@export_group("Air Dash")
## Whether the player has the air dash. It never protects from hits.
@export var air_dash_enabled: bool = true
@export var air_dash_distance: float = 220.0
@export_range(0.05, 1.0, 0.01) var air_dash_duration: float = 0.2

@export_group("Dodge Jump")
## Forward speed of a jump made right after a ground dodge.
@export var dodge_jump_speed: float = 700.0
## How long after a dodge ends a jump still gets the boost.
@export_range(0.0, 0.5, 0.01) var dodge_jump_window: float = 0.15
## How quickly the extra speed fades in the air while holding forward.
@export var dodge_jump_slowdown: float = 300.0

var _is_air_dash: bool = false
var _has_air_dash: bool = true
var _timer: float = 0.0
var _cooldown_timer: float = 0.0
var _buffer_timer: float = 0.0
var _jump_timer: float = 0.0


func update_input(delta: float) -> void:
	_cooldown_timer = maxf(_cooldown_timer - delta, 0.0)
	_jump_timer = maxf(_jump_timer - delta, 0.0)
	if Input.is_action_just_pressed("dodge"):
		# At least one tick, so a press still works with buffering set to zero.
		_buffer_timer = maxf(dodge_buffer_time, delta)
	else:
		_buffer_timer = maxf(_buffer_timer - delta, 0.0)


func wants_dodge() -> bool:
	return _buffer_timer > 0.0


func can_start(is_airborne: bool) -> bool:
	if _cooldown_timer > 0.0:
		return false
	return not is_airborne or (air_dash_enabled and _has_air_dash)


## Starts an air dash when airborne, otherwise a dodge. Returns its speed.
func start(is_airborne: bool) -> float:
	_is_air_dash = is_airborne
	_buffer_timer = 0.0
	if is_airborne:
		_has_air_dash = false
	_timer = _get_duration()
	var distance: float = air_dash_distance if is_airborne else dodge_distance
	return distance / _timer


## Returns true once the movement is over.
func advance(delta: float) -> bool:
	_timer -= delta
	# Half a tick of tolerance stops rounding from adding an extra tick.
	return _timer < delta * 0.5


func finish() -> void:
	_cooldown_timer = dodge_cooldown
	_jump_timer = 0.0 if _is_air_dash else dodge_jump_window


## Allows one more air dash. Called while standing on the ground.
func restore_air_dash() -> void:
	_has_air_dash = true


func has_jump_boost() -> bool:
	return _jump_timer > 0.0


func clear_jump_boost() -> void:
	_jump_timer = 0.0


## From 0.0 at the start to 1.0 at the end.
func get_progress() -> float:
	return 1.0 - _timer / _get_duration()


func _get_duration() -> float:
	return air_dash_duration if _is_air_dash else dodge_duration
