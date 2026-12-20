extends CanvasLayer
## Shows the player's health.

@export var player: Player

@onready var _health_bar: HealthBar = $HealthBar


func _ready() -> void:
	_health_bar.track(player.health)
