extends BlessingEffect
## The last attack of a light combo sends a blade of sunlight forward.

@export var blade_scene: PackedScene

var _blade: Projectile


func begin() -> void:
	player.combat.swung.connect(_on_swung)


func enter_room() -> void:
	# One still flying would arrive in the new room.
	if is_instance_valid(_blade):
		_blade.queue_free()


func _on_swung(attack: AttackData) -> void:
	if attack != player.combat.weapon.light_combo[-1]:
		return
	_blade = blade_scene.instantiate() as Projectile
	_blade.direction = player.get_facing()
	_blade.bonuses = player.combat.damage_bonuses
	# Starts inside the player, so it cannot begin beyond a wall.
	_blade.position = player.position
	player.add_sibling(_blade)
