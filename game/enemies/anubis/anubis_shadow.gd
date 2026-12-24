class_name AnubisShadow
extends Node2D
## A shadow of Anubis that makes one attack and fades. It cannot be hurt.

enum Move { THRUST, PLUNGE }
enum State { WINDUP, STRIKE, FADE }

const FADE_TIME: float = 0.35

@export var fall_speed: float = 1900.0
@export var thrust_speed: float = 1500.0

## Set these before adding it to the tree.
var move: Move = Move.THRUST
var attack: AttackData
var facing: float = 1.0
var windup: float = 0.6
## Where a plunge ends.
var floor_y: float = 0.0

var _state: State = State.WINDUP
var _timer: float = 0.0
var _duration: float = 0.0

@onready var _visual: AnubisVisual = $Visual
@onready var _hitbox: Hitbox = $Hitbox
@onready var _wall_check: RayCast2D = $WallCheck


func _ready() -> void:
	_visual.face(facing)
	_wall_check.target_position.x = absf(_wall_check.target_position.x) * facing
	_enter_state(State.WINDUP, windup)
	_update_visual()


func _physics_process(delta: float) -> void:
	_timer -= delta
	var is_done: bool = _timer < delta * 0.5
	match _state:
		State.WINDUP:
			if is_done:
				_hitbox.begin_swing(attack, facing)
				_enter_state(State.STRIKE, attack.active if move == Move.THRUST else 2.0)
		State.STRIKE:
			_process_strike(delta, is_done)
		State.FADE:
			if is_done:
				queue_free()
	_update_visual()


func fade() -> void:
	if _state != State.FADE:
		_enter_state(State.FADE, FADE_TIME)


func _process_strike(delta: float, is_done: bool) -> void:
	if move == Move.PLUNGE:
		position.y = minf(position.y + fall_speed * delta, floor_y)
		is_done = is_equal_approx(position.y, floor_y)
	else:
		_wall_check.force_raycast_update()
		if not _wall_check.is_colliding():
			position.x += facing * thrust_speed * delta
	_hitbox.strike()
	if is_done:
		_enter_state(State.FADE, FADE_TIME)


func _enter_state(state: State, duration: float) -> void:
	_state = state
	_duration = maxf(duration, 0.01)
	_timer = _duration


func _update_visual() -> void:
	var progress: float = 1.0 - _timer / _duration
	match _state:
		State.WINDUP:
			_visual.show_progress(&"thrust_windup" if move == Move.THRUST else &"hang", progress)
			modulate.a = minf(progress * 4.0, 1.0)
		State.STRIKE:
			_visual.show_progress(&"thrust" if move == Move.THRUST else &"plunge", progress)
		State.FADE:
			_visual.show_frame(&"recover" if move == Move.THRUST else &"stuck", 0)
			modulate.a = 1.0 - progress
