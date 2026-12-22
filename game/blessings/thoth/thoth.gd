extends BlessingEffect
## Hits do more damage to enemies that are far from the player.

const SPARK_COLOR: Color = Color(0.37, 0.95, 0.89)

## Measured from the player's center to the nearest part of the enemy. Just
## inside the khopesh's reach, far inside the spear's, and beyond the daggers'.
@export var min_distance: float = 115.0
@export var damage_multiplier: float = 1.3


func begin() -> void:
	player.combat.damage_bonuses.multipliers.append(_get_multiplier)
	player.combat.damage_bonuses.hit_made.connect(_on_hit_made)


func _get_multiplier(target: Hurtbox) -> float:
	return damage_multiplier if _is_far(target) else 1.0


func _on_hit_made(target: Hurtbox) -> void:
	if _is_far(target):
		HitEffect.spawn(target, target.get_center(), player.get_facing(), 1, SPARK_COLOR)


func _is_far(target: Hurtbox) -> bool:
	return target.get_distance_to(player.get_center()) >= min_distance
