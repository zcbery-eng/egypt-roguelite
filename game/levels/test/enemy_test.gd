extends Node2D
## Restarts the enemy test room when the player dies or every enemy is defeated.

const RESTART_DELAY: float = 2.0

var _enemies_left: int = 0
var _is_restarting: bool = false

@onready var _player: Player = $Player
@onready var _enemies: Node2D = $Enemies


func _ready() -> void:
	_player.died.connect(_restart)
	for enemy: UndeadWarrior in _enemies.get_children():
		_enemies_left += 1
		enemy.died.connect(_on_enemy_died)


func _on_enemy_died() -> void:
	_enemies_left -= 1
	if _enemies_left == 0:
		_restart()


func _restart() -> void:
	if _is_restarting:
		return
	_is_restarting = true
	await get_tree().create_timer(RESTART_DELAY).timeout
	get_tree().reload_current_scene()
