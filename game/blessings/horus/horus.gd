extends BlessingEffect
## Landing a downward attack bounces the player and restores the air dash.

@export var bounce_height: float = 150.0


func begin() -> void:
	player.hit_landed.connect(_on_hit_landed)


func _on_hit_landed(_attack: AttackData) -> void:
	if player.combat.is_down_attack():
		player.bounce(bounce_height)
		player.dodge.restore_air_dash()
