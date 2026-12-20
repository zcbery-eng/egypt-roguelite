class_name BlessingEffect
extends Node2D
## Base for a lasting blessing. Sits on the player until the run ends.
##
## Effects listen to the player and never change shared weapon or attack data.

var player: Player


## Called once, when the player receives the blessing.
func begin() -> void:
	pass


func enter_room() -> void:
	pass


func enemy_defeated() -> void:
	pass


## False while the blessing is used up or waiting. Dims its icon.
func is_ready() -> bool:
	return true
