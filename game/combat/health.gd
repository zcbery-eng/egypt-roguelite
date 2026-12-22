class_name Health
extends Node
## Tracks health for anything that can be damaged.

signal changed(current: int, maximum: int)
signal depleted
## Emitted when last_stand prevented a death.
signal saved

@export var max_health: int = 100

## Health left by the next blow that would kill, once. Zero for none.
var last_stand: int = 0

@onready var current: int = max_health


func take_damage(amount: int) -> void:
	if is_depleted() or amount <= 0:
		return
	current = maxi(current - amount, 0)
	var is_saved: bool = is_depleted() and last_stand > 0
	if is_saved:
		current = last_stand
		last_stand = 0
	changed.emit(current, max_health)
	if is_saved:
		saved.emit()
	elif is_depleted():
		depleted.emit()


## Restores some health. Does nothing once depleted.
func heal(amount: int) -> void:
	if is_depleted() or amount <= 0 or is_full():
		return
	current = mini(current + amount, max_health)
	changed.emit(current, max_health)


func restore() -> void:
	current = max_health
	changed.emit(current, max_health)


func is_full() -> bool:
	return current >= max_health


func is_depleted() -> bool:
	return current <= 0
