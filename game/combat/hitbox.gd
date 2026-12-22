class_name Hitbox
extends ShapeCast2D
## Finds hurtboxes inside an attack's reach. Each target is hit once per swing.
##
## Checks on demand instead of using Area2D signals, so a hit registers on the
## exact tick the attack becomes active. Solid walls block hits; one-way
## platforms do not.

const WORLD_MASK: int = 1

## For bodies that hurt to touch. Hits again as soon as a target can be hurt, and
## pushes it away from the body.
@export var is_contact: bool = false

## Extra damage for hits made by the player. Optional.
var bonuses: DamageBonuses

var _attack: AttackData
var _direction: float = 1.0
var _already_hit: Array[Hurtbox] = []
var _is_first_strike: bool = true


func begin_swing(attack: AttackData, direction: float) -> void:
	_attack = attack
	_direction = direction
	_already_hit.clear()
	_is_first_strike = true
	var rectangle := RectangleShape2D.new()
	rectangle.size = attack.hitbox_size
	shape = rectangle
	position = Vector2(attack.hitbox_offset.x * direction, attack.hitbox_offset.y)


## Hits every new target in reach. Returns true if at least one hit landed.
func strike() -> bool:
	if _is_first_strike:
		_is_first_strike = false
		SoundEffect.play_from(self, _attack.swing_sound)
	force_shapecast_update()
	var has_landed: bool = false
	for i: int in get_collision_count():
		var hurtbox := get_collider(i) as Hurtbox
		if hurtbox == null or hurtbox in _already_hit:
			continue
		if _is_behind_wall(hurtbox):
			continue
		var direction: float = _direction
		if is_contact:
			if hurtbox.ignores_contact:
				continue
			direction = 1.0 if hurtbox.get_center().x >= global_position.x else -1.0
		else:
			_already_hit.append(hurtbox)
		var attack: AttackData = _attack if bonuses == null else bonuses.apply(_attack, hurtbox)
		if hurtbox.receive_hit(attack, direction):
			has_landed = true
			if bonuses != null:
				bonuses.hit_made.emit(hurtbox)
	return has_landed


func _is_behind_wall(hurtbox: Hurtbox) -> bool:
	# Measured from the attacker's body, since the hitbox itself may overlap a wall
	# or, for downward attacks, the floor below.
	var body: Vector2 = (get_parent() as Node2D).global_position
	var origin := Vector2(body.x, minf(global_position.y, body.y - 1.0))
	var query := PhysicsRayQueryParameters2D.create(origin, hurtbox.get_center(), WORLD_MASK)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()
