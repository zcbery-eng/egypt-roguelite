class_name BossBar
extends CanvasLayer
## A boss's name and health across the top of the screen. Hidden until shown.

@export var health: Health

var title: String = "":
	set(value):
		title = value
		if is_node_ready():
			_name_label.text = value

@onready var _name_label: Label = $Name
@onready var _health_bar: HealthBar = $HealthBar


func _ready() -> void:
	_name_label.text = title
	_health_bar.track(health)
