class_name Room
extends Node2D
## One handcrafted room of a run. Needs Entrance, Exit and Enemies child nodes.
##
## Holds no player. Run places the player and decides what reaching the exit does.

signal exit_reached
signal enemy_defeated
## Every enemy has been defeated.
signal cleared

## The area the camera may show. At least 1920x1080.
@export var bounds: Rect2i = Rect2i(0, 0, 1920, 1080)
## Direction the player faces on arrival. 1.0 is right, -1.0 is left.
@export var entrance_facing: float = 1.0

var _enemies_left: int = 0

@onready var _entrance: Marker2D = $Entrance
@onready var _exit: Area2D = $Exit
@onready var _enemies: Node2D = $Enemies


func _ready() -> void:
	_exit.body_entered.connect(_on_exit_entered)
	for enemy: UndeadWarrior in _enemies.get_children():
		_enemies_left += 1
		enemy.died.connect(_on_enemy_died)


func get_entrance_position() -> Vector2:
	return _entrance.global_position


func get_enemy_count() -> int:
	return _enemies.get_child_count()


func is_cleared() -> bool:
	return _enemies_left == 0


func _on_enemy_died() -> void:
	_enemies_left -= 1
	enemy_defeated.emit()
	if is_cleared():
		cleared.emit()


func _on_exit_entered(_body: Node2D) -> void:
	exit_reached.emit()
