class_name Hurtbox
extends Area2D
## The area of a character that attacks can hit.

signal hit_received(attack: AttackData, direction: float)
signal hit_blocked

const BLOCK_SPARK_COLOR: Color = Color(0.37, 0.95, 0.89)

@export var health: Health
@export var spark_color: Color = Color(1.0, 0.82, 0.35)

## Hits that will be stopped without any harm.
var blocks_left: int = 0
## True while touching enemies is harmless. Their attacks still hit.
var ignores_contact: bool = false

var _invulnerability_timer: float = 0.0


func _physics_process(delta: float) -> void:
	_invulnerability_timer = maxf(_invulnerability_timer - delta, 0.0)


## Direction is 1.0 when hit toward the right, -1.0 toward the left.
## Returns false if the hit had no effect.
func receive_hit(attack: AttackData, direction: float) -> bool:
	if is_invulnerable() or health.is_depleted():
		return false
	if blocks_left > 0:
		blocks_left -= 1
		SoundEffect.play_from(self, attack.hit_sound)
		HitEffect.spawn(self, get_center(), direction, attack.stagger_power, BLOCK_SPARK_COLOR)
		hit_blocked.emit()
		return true
	health.take_damage(attack.damage)
	SoundEffect.play_from(self, attack.hit_sound)
	HitEffect.spawn(self, get_center(), direction, attack.stagger_power, spark_color)
	hit_received.emit(attack, direction)
	return true


## Ignores hits for a while. Never shortens protection that is already active.
func grant_invulnerability(duration: float) -> void:
	_invulnerability_timer = maxf(_invulnerability_timer, duration)


func is_invulnerable() -> bool:
	return _invulnerability_timer > 0.0


## From a global point to the nearest part of the hit area. Zero inside it.
func get_distance_to(point: Vector2) -> float:
	var shape_owner: int = get_shape_owners()[0]
	var area: Rect2 = shape_owner_get_shape(shape_owner, 0).get_rect()
	var local: Vector2 = shape_owner_get_transform(shape_owner).affine_inverse() * to_local(point)
	return local.distance_to(local.clamp(area.position, area.end))


## Middle of the hit area, in global coordinates.
func get_center() -> Vector2:
	return to_global(shape_owner_get_transform(get_shape_owners()[0]).origin)
