extends BlessingEffect
## Each defeated enemy restores a little health.

@export var heal: int = 6


func enemy_defeated() -> void:
	player.health.heal(heal)
