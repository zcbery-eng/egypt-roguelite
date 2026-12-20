extends BlessingEffect
## The first hit in each room does no damage.

## Protection after a blocked hit.
@export var protection: float = 0.6


func begin() -> void:
	player.hurtbox.hit_blocked.connect(_on_hit_blocked)
	enter_room()


func enter_room() -> void:
	player.hurtbox.blocks_left = 1


func is_ready() -> bool:
	return player.hurtbox.blocks_left > 0


func _on_hit_blocked() -> void:
	player.hurtbox.grant_invulnerability(protection)
