extends BlessingEffect
## Every few hits in a row, one does more damage. Being hurt starts the count
## again.

const SPARK_COLOR: Color = Color(1.0, 0.85, 0.4)

@export var hits_needed: int = 5
@export var damage_multiplier: float = 2.0

var _count: int = 0


func begin() -> void:
	player.combat.damage_bonuses.multipliers.append(_get_multiplier)
	player.combat.damage_bonuses.hit_made.connect(_on_hit_made)
	player.hit_taken.connect(_on_hit_taken)


## True when the next hit is the strong one.
func is_ready() -> bool:
	return _count == hits_needed - 1


func _get_multiplier(_target: Hurtbox) -> float:
	return damage_multiplier if is_ready() else 1.0


func _on_hit_made(target: Hurtbox) -> void:
	if is_ready():
		HitEffect.spawn(target, target.get_center(), player.get_facing(), 3, SPARK_COLOR)
	_count = (_count + 1) % hits_needed


func _on_hit_taken(_attack: AttackData) -> void:
	_count = 0
