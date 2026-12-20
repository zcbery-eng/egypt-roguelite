class_name BlessingSet
extends Node2D
## The blessings gathered in this run. A child of the player.

signal changed

var owned: Array[BlessingData] = []
## The lasting blessings' effects, oldest first.
var effects: Array[BlessingEffect] = []
## Icons matching effects.
var icons: Array[Texture2D] = []

@onready var _player: Player = get_parent()


func grant(blessing: BlessingData) -> void:
	owned.append(blessing)
	_player.health.heal(blessing.heal)
	if blessing.effect != null:
		var effect := blessing.effect.instantiate() as BlessingEffect
		effect.player = _player
		add_child(effect)
		effects.append(effect)
		icons.append(blessing.icon)
		effect.begin()
	changed.emit()


func can_offer(blessing: BlessingData) -> bool:
	var is_wasted_heal: bool = blessing.heal > 0 and _player.health.is_full()
	return blessing not in owned and not is_wasted_heal


func enter_room() -> void:
	for effect: BlessingEffect in effects:
		effect.enter_room()


func enemy_defeated() -> void:
	for effect: BlessingEffect in effects:
		effect.enemy_defeated()
