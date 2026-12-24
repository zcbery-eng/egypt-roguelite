class_name FallingStream
extends Sprite2D
## Water or sand falling without end. Its texture has to tile downward, with
## region and texture repeat turned on.

const STIR_INTERVAL: float = 0.09
const STIR_PUSH: float = 0.3

## In art pixels per second.
@export var speed: float = 90.0

## The water it falls into, if any, which it keeps stirring.
@export var pool: Water

var _fallen: float = 0.0
var _stir_timer: float = 0.0


func _process(delta: float) -> void:
	_fallen = fposmod(_fallen + speed * delta, texture.get_height())
	# Whole art pixels keep the picture on the pixel grid.
	region_rect.position.y = -floorf(_fallen)


func _physics_process(delta: float) -> void:
	if pool == null:
		return
	_stir_timer -= delta
	if _stir_timer <= 0.0:
		_stir_timer = STIR_INTERVAL
		var width: float = region_rect.size.x * scale.x
		pool.ripple(global_position.x + randf() * width, randf_range(-STIR_PUSH, STIR_PUSH))
