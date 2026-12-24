class_name Wader
extends Node
## Lets a character stir the water it steps in: a splash when its feet break the
## surface, and small ripples while it wades. Add it below the character.

## Leaving the water throws up less than falling into it.
const EXIT_SCALE: float = 0.5
## Feet are measured slightly above the floor, so standing at the bottom counts.
const FOOT_LIFT: float = 4.0

## Height from the feet to where the character starts to swim.
@export var wading_depth: float = 60.0
## Distance between two steps.
@export var stride: float = 105.0

var _water: Water
var _walked: float = 0.0
var _last_velocity: Vector2 = Vector2.ZERO

@onready var _body: CharacterBody2D = get_parent()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_water):
		# The room it belonged to is gone.
		_water = null
	var feet: Vector2 = _body.global_position - Vector2(0.0, FOOT_LIFT)
	var water: Water = Water.at(_body, feet)
	if water != _water:
		_cross(water)
	elif water != null and _body.is_on_floor() and feet.y - water.global_position.y < wading_depth:
		_walked += absf(_body.velocity.x) * delta
		if _walked >= stride:
			_walked = 0.0
			water.wade(feet.x)
	# Landing clears the speed in the same tick.
	_last_velocity = _body.velocity


func _cross(water: Water) -> void:
	var is_entering: bool = water != null
	var crossed: Water = water if is_entering else _water
	var speed: float = maxf(absf(_last_velocity.y), absf(_body.velocity.y))
	_water = water
	if speed >= Water.MIN_SPLASH_SPEED:
		crossed.splash(_body.global_position.x, speed if is_entering else speed * EXIT_SCALE)
	elif is_entering:
		crossed.wade(_body.global_position.x)
	_walked = 0.0
