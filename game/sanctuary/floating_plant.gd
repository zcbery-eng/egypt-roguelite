class_name FloatingPlant
extends Sprite2D
## Rides the waves of the water it is a child of.

@onready var _water: Water = get_parent()
@onready var _rest_y: float = position.y


func _process(_delta: float) -> void:
	var middle: float = global_position.x + get_rect().get_center().x * scale.x
	position.y = _rest_y + _water.get_surface_y(middle) - _water.global_position.y
