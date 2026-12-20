extends Node2D
## Restarts the combat test room when the player dies.

const RESTART_DELAY: float = 1.5

@onready var _player: Player = $Player


func _ready() -> void:
	_player.died.connect(_on_player_died)


func _on_player_died() -> void:
	await get_tree().create_timer(RESTART_DELAY).timeout
	get_tree().reload_current_scene()
