extends BlessingEffect
## The air dash cuts every enemy it passes through. Touching them is harmless
## during the dash, but their attacks still hit.

@export var attack: AttackData

var _was_dashing: bool = false

@onready var _hitbox: Hitbox = $Hitbox


func begin() -> void:
	_hitbox.bonuses = player.combat.damage_bonuses


func _physics_process(_delta: float) -> void:
	var is_dashing: bool = player.is_air_dashing()
	if is_dashing:
		if not _was_dashing:
			_hitbox.begin_swing(attack, player.get_facing())
		_hitbox.strike()
	_was_dashing = is_dashing
	player.hurtbox.ignores_contact = is_dashing
