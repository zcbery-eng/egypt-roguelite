class_name TemplePriest
extends Enemy
## Keeps its distance and throws slow bolts of water at where the player stands.
##
## It backs away slower than the player runs, and any hit interrupts it, so it is
## beaten by closing in. It never leaves its floor.

## Closer than this it backs away, still facing the player.
@export var keep_distance: float = 300.0
@export var retreat_speed: float = 130.0
## Least time between recovering from one bolt and raising its staff again.
@export var cast_pause: float = 0.6
@export var bolt_scene: PackedScene
## Where bolts start, from its feet, when facing right.
@export var bolt_offset: Vector2 = Vector2(66, -150)
## Steepest bolt, in degrees from level.
@export_range(0.0, 90.0, 1.0) var max_bolt_angle: float = 65.0
@export var cast_sound: AudioStream

var _pause_timer: float = 0.0


func _process_chase() -> void:
	_pause_timer -= get_physics_process_delta_time()
	if not _is_player_within(give_up_range):
		_enter_state(State.PATROL)
		return
	_face_player()
	var can_see: bool = _is_player_within(attack_range) and _has_clear_view()
	if can_see and _pause_timer <= 0.0:
		_enter_state(State.WINDUP)
		return
	var distance: float = absf(_player.global_position.x - global_position.x)
	var way: float = 0.0
	if can_see and distance < keep_distance:
		way = -_facing
	elif not can_see and distance > keep_distance:
		way = _facing
	if way != 0.0 and _is_blocked_toward(way):
		way = 0.0
	velocity.x = way * (chase_speed if way == _facing else retreat_speed) * _get_speed_scale()


## The bolt does the hitting.
func _strike() -> bool:
	return false


func _enter_state(state: State) -> void:
	super(state)
	match state:
		State.ALERT:
			_pause_timer = 0.0
		State.WINDUP:
			SoundEffect.play_from(self, cast_sound)
		State.STRIKE:
			_throw_bolt()
		State.RECOVER, State.STAGGERED:
			_pause_timer = cast_pause


func _throw_bolt() -> void:
	var start: Vector2 = _get_bolt_start()
	var bolt := bolt_scene.instantiate() as Projectile
	bolt.attack = attack
	bolt.direction = _facing
	bolt.heading = _get_aim(start)
	bolt.position = get_parent().to_local(start) if get_parent() is Node2D else start
	SoundEffect.play_from(self, attack.swing_sound)
	add_sibling.call_deferred(bolt)


## The tip of its staff, or its body when the tip is inside a wall.
func _get_bolt_start() -> Vector2:
	var tip := global_position + Vector2(bolt_offset.x * _facing, bolt_offset.y)
	_sight_check.target_position = _sight_check.to_local(tip)
	_sight_check.force_raycast_update()
	return _sight_check.global_position if _sight_check.is_colliding() else tip


## At where the player is now, but never behind it.
func _get_aim(from: Vector2) -> Vector2:
	var offset: Vector2 = _player.get_center() - from
	if offset.x * _facing <= 0.0 and absf(offset.y) < absf(offset.x):
		return Vector2(_facing, 0.0)
	var limit: float = deg_to_rad(max_bolt_angle)
	var angle: float = clampf(atan2(offset.y, maxf(offset.x * _facing, 0.0)), -limit, limit)
	return Vector2(cos(angle) * _facing, sin(angle))


## Like _is_blocked_ahead(), but also for walking backward.
func _is_blocked_toward(direction: float) -> bool:
	if is_on_wall() and get_wall_normal().x * direction < 0.0:
		return true
	var reach: float = absf(_ledge_check.position.x)
	_ledge_check.position.x = reach * direction
	_ledge_check.force_raycast_update()
	var has_floor: bool = _ledge_check.is_colliding()
	_ledge_check.position.x = reach * _facing
	return not has_floor
