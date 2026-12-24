class_name Ambience
extends Node2D
## Background sounds of a place. Its children are looping players, which start
## and stop together. They keep playing while the game is paused.

const FADE_IN_TIME: float = 1.5

var _fade: Tween
var _volumes: Dictionary[Node, float] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for player: Node in get_children():
		_volumes[player] = player.volume_linear
		player.play(randf() * player.stream.get_length())
	_set_level(0.0)
	fade_to(1.0, FADE_IN_TIME)


func fade_to(level: float, duration: float) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_level, 1.0 - level, level, duration)


func _set_level(level: float) -> void:
	for player: Node in _volumes:
		player.volume_linear = _volumes[player] * level
