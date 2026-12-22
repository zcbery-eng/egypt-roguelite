class_name AnkhDrop
extends CharacterBody2D
## An ankh that bursts out of a defeated enemy and lies on the ground.
##
## Flies to the player once they are near, or from anywhere after call_in().
## Run counts it when it arrives.

signal collected(amount: int)

const GRAVITY: float = 2200.0
const FRICTION: float = 900.0
## Share of the speed kept when bouncing off the floor or a wall.
const BOUNCE: float = 0.4
## Slower landings end the bouncing.
const MIN_BOUNCE_SPEED: float = 200.0
const COLLECT_DISTANCE: float = 40.0
const HOVER_HEIGHT: float = 4.0

## Distance from the middle of the player at which it starts flying to them.
@export var pull_range: float = 190.0
@export var pull_acceleration: float = 4000.0
@export var max_pull_speed: float = 1500.0
## Time to burst out and be seen before it can be pulled in.
@export var pull_delay: float = 0.45
@export var pickup_sound: AudioStream

## How many ankhs it is worth.
var amount: int = 1

var _age: float = 0.0
var _pull_speed: float = 0.0
var _is_called: bool = false

@onready var _player := get_tree().get_first_node_in_group("player") as Player
@onready var _icon: Sprite2D = $Icon
@onready var _hover_offset: float = randf() * TAU


func _physics_process(delta: float) -> void:
	_age += delta
	if _is_pulled():
		_fly_to_player(delta)
	else:
		_pull_speed = 0.0
		_fall(delta)
	_icon.offset.y = roundf(sin(_age * 4.0 + _hover_offset) * HOVER_HEIGHT * 0.5) / _icon.scale.y


## Brings it to the player from wherever it is.
func call_in() -> void:
	_is_called = true


func collect() -> void:
	SoundEffect.play_from(self, pickup_sound)
	collected.emit(amount)
	queue_free()


func _is_pulled() -> bool:
	if _age < pull_delay or _player.is_dead():
		return false
	# Once on its way it never lets go.
	return _is_called or _pull_speed > 0.0 or _get_offset().length() <= pull_range


func _get_offset() -> Vector2:
	return _player.get_center() - global_position


## Passes through floors and walls, so nothing can keep it from the player.
func _fly_to_player(delta: float) -> void:
	_pull_speed = minf(_pull_speed + pull_acceleration * delta, max_pull_speed)
	var offset: Vector2 = _get_offset()
	var step: float = _pull_speed * delta
	if offset.length() <= COLLECT_DISTANCE + step:
		collect()
		return
	velocity = Vector2.ZERO
	global_position += offset.normalized() * step


func _fall(delta: float) -> void:
	if is_on_floor() and velocity.is_zero_approx():
		return
	velocity.y += GRAVITY * delta
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
	var before: Vector2 = velocity
	move_and_slide()
	if is_on_wall():
		velocity.x = -before.x * BOUNCE
	if is_on_floor():
		velocity.y = -before.y * BOUNCE if before.y > MIN_BOUNCE_SPEED else 0.0
