class_name DamageBonuses
extends RefCounted
## Extra damage the player's blessings give to every hit, whatever made it.
##
## Share the player's own (PlayerCombat.damage_bonuses) with any Hitbox that
## strikes for the player. Never changes shared attack data.

## Emitted after a hit took effect.
signal hit_made(target: Hurtbox)

## Each takes the target Hurtbox and returns a multiplier, 1.0 for no bonus.
## It must not count or change anything: the hit may still have no effect.
var multipliers: Array[Callable] = []


## The attack to use against this target.
func apply(attack: AttackData, target: Hurtbox) -> AttackData:
	var total: float = 1.0
	for multiplier: Callable in multipliers:
		total *= multiplier.call(target)
	if total == 1.0:
		return attack
	var stronger := attack.duplicate() as AttackData
	stronger.damage = roundi(attack.damage * total)
	return stronger
