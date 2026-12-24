class_name Enemy
extends CharacterBody2D
## A ground enemy: patrols, notices the player, approaches and attacks.
##
## The attack has a clear warning before it and an opening after it. Hits with
## enough stagger power interrupt it; weaker ones only deal damage. The undead
## warrior uses this script as it is. Extend it for other ways of attacking.

signal died

enum State { PATROL, ALERT, CHASE, WINDUP, STRIKE, RECOVER, STAGGERED, DEAD }

const GRAVITY: float = 3000.0
const FRICTION: float = 2400.0
const FLASH_TIME: float = 0.1
## Feet closer in height than this count as the same floor.
const FLOOR_TOLERANCE: float = 10.0
const ONE_WAY_PLATFORM_LAYER: int = 2
## Far enough into a one-way platform to fall through it.
const DROP_THROUGH_DISTANCE: float = 4.0
const CORPSE_TIME: float = 1.0
## The collapse finishes early and the remains lie still until removed.
const COLLAPSE_TIME: float = 0.6

@export var attack: AttackData
## What the player earns for defeating it in a run.
@export var ankhs: int = 5
## Damage for touching the enemy, as a share of its attack's damage.
@export_range(0.0, 1.0, 0.05) var contact_damage_ratio: float = 0.5
## Attacks with at least this much stagger power interrupt the enemy.
@export var stagger_resistance: int = 2
@export var stagger_duration: float = 0.6
## After recovering from a stagger, how long it cannot be staggered again.
## Stops repeated heavy attacks from locking it in place.
@export var stagger_immunity: float = 1.0
@export var alert_sound: AudioStream
@export var death_sound: AudioStream

@export_group("Movement")
@export var patrol_speed: float = 90.0
@export var chase_speed: float = 230.0
## How far it wanders to each side of where it was placed.
@export var patrol_distance: float = 140.0
## Drops off ledges and through one-way platforms while chasing a player who is
## lower down. Never on patrol.
@export var follows_off_ledges: bool = false

@export_group("Awareness")
## Horizontal and vertical distance at which it notices the player.
@export var notice_range: Vector2 = Vector2(420, 120)
## Distance at which it gives up a chase. Keep larger than notice_range.
@export var give_up_range: Vector2 = Vector2(650, 300)
## Pause between noticing the player and giving chase.
@export var alert_time: float = 0.35
## Distance at which it starts its attack.
@export var attack_range: Vector2 = Vector2(110, 90)

var _state: State = State.PATROL
var _state_timer: float = 0.0
var _hit_stop_timer: float = 0.0
var _stagger_immunity_timer: float = 0.0
var _flash_timer: float = 0.0
## 1.0 when facing right, -1.0 when facing left.
var _facing: float = -1.0
var _player: Player

@onready var health: Health = $Health
## Middle of its patrol.
@onready var _home_x: float = global_position.x
@onready var _home_y: float = global_position.y
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _hitbox: Hitbox = $Hitbox
@onready var _contact_hitbox: Hitbox = $ContactHitbox
@onready var _ledge_check: RayCast2D = $LedgeCheck
@onready var _sight_check: RayCast2D = $SightCheck
@onready var _visual: EnemyVisual = $Visual
@onready var _alert_label: Label = $AlertLabel


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	_hurtbox.hit_received.connect(_on_hit_received)
	_set_up_contact()
	_set_facing(_facing)
	_enter_state(State.PATROL)
	_update_visual(0.0)


func _physics_process(delta: float) -> void:
	if _hit_stop_timer > delta * 0.5:
		_hit_stop_timer -= delta
		return

	_flash_timer = maxf(_flash_timer - delta, 0.0)
	_stagger_immunity_timer = maxf(_stagger_immunity_timer - delta, 0.0)
	_state_timer -= delta
	_apply_gravity(delta)

	match _state:
		State.PATROL:
			_process_patrol()
		State.CHASE:
			_process_chase()
		_:
			_move_in_timed_state(delta)
			# Half a tick of tolerance rounds to the nearest whole tick.
			if _state_timer < delta * 0.5:
				_finish_timed_state()
	if _state == State.STRIKE and _strike():
		_hit_stop_timer = attack.hit_stop
	# Checked after the attack, so a hit by both counts as the attack.
	elif _hurts_to_touch() and _contact_hitbox.strike():
		_hit_stop_timer = attack.hit_stop
	move_and_slide()
	_update_visual(delta)


## Hits whoever is in reach. Returns true if it landed. Override for attacks that
## do not come from the body.
func _strike() -> bool:
	return _hitbox.strike()


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta


func _hurts_to_touch() -> bool:
	return _state not in [State.STAGGERED, State.DEAD]


## Makes the whole body hurt to touch, based on the enemy's own attack.
func _set_up_contact() -> void:
	var body: CollisionShape2D = $CollisionShape2D
	var contact := attack.duplicate() as AttackData
	contact.damage = roundi(attack.damage * contact_damage_ratio)
	contact.hitbox_size = (body.shape as RectangleShape2D).size
	contact.hitbox_offset = body.position
	contact.swing_sound = null
	_contact_hitbox.begin_swing(contact, 1.0)


func _process_patrol() -> void:
	if _is_player_within(notice_range) and _has_clear_view():
		_enter_state(State.ALERT)
		return
	var offset: float = global_position.x - _home_x
	var is_leaving_area: bool = absf(offset) > patrol_distance and offset * _facing > 0.0
	if is_leaving_area or _is_blocked_ahead():
		_set_facing(-_facing)
	velocity.x = _facing * patrol_speed * _get_speed_scale()


func _process_chase() -> void:
	if not _is_player_within(give_up_range):
		_enter_state(State.PATROL)
		return
	_face_player()
	if _is_player_within(attack_range) and _has_clear_view():
		_enter_state(State.WINDUP)
		return
	# Wait underneath a player it cannot reach instead of jittering.
	var is_below_or_above: bool = absf(_player.global_position.x - global_position.x) < 10.0
	var is_blocked: bool = _is_wall_ahead() if _can_drop_to_player() else _is_blocked_ahead()
	var should_wait: bool = is_below_or_above or is_blocked
	velocity.x = 0.0 if should_wait else _facing * chase_speed * _get_speed_scale()
	if is_below_or_above and _can_drop_to_player() and _is_on_one_way_platform():
		global_position.y += DROP_THROUGH_DISTANCE


## Water slows walking enemies as much as it slows the player.
func _get_speed_scale() -> float:
	var water: Water = Water.at(self, _hurtbox.get_center())
	return water.speed_scale if water != null else 1.0


## Movement in every state except patrol and chase. Override for moving attacks.
func _move_in_timed_state(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)


func _finish_timed_state() -> void:
	match _state:
		State.WINDUP:
			_enter_state(State.STRIKE)
		State.STRIKE:
			_enter_state(State.RECOVER)
		State.STAGGERED:
			_stagger_immunity_timer = stagger_immunity
			_enter_state(State.CHASE)
		State.ALERT, State.RECOVER:
			_enter_state(State.CHASE)
		State.DEAD:
			queue_free()


func _enter_state(state: State) -> void:
	_state = state
	match state:
		State.PATROL:
			# After dropping to another floor, patrol where it ended up.
			if absf(global_position.y - _home_y) > FLOOR_TOLERANCE:
				_home_x = global_position.x
				_home_y = global_position.y
		State.ALERT:
			_state_timer = alert_time
			SoundEffect.play_from(self, alert_sound)
			velocity.x = 0.0
			_face_player()
		State.WINDUP:
			_state_timer = attack.windup
			velocity.x = 0.0
		State.STRIKE:
			_state_timer = attack.active
			_hitbox.begin_swing(attack, _facing)
		State.RECOVER:
			_state_timer = attack.recovery
		State.STAGGERED:
			_state_timer = stagger_duration
		State.DEAD:
			_state_timer = CORPSE_TIME
			SoundEffect.play_from(self, death_sound)
	_alert_label.visible = state == State.ALERT


func _on_hit_received(hit: AttackData, direction: float) -> void:
	_hit_stop_timer = hit.hit_stop
	_flash_timer = FLASH_TIME

	var is_immune: bool = _stagger_immunity_timer > 0.0 and not hit.breaks_stagger_immunity
	var can_be_staggered: bool = _state != State.STAGGERED and not is_immune
	var is_staggered: bool = can_be_staggered and hit.stagger_power >= stagger_resistance
	if health.is_depleted() or is_staggered:
		velocity = Vector2(hit.knockback.x * direction, hit.knockback.y)
		_set_facing(-direction)
	if health.is_depleted():
		_enter_state(State.DEAD)
		died.emit()
	elif is_staggered:
		_enter_state(State.STAGGERED)
	elif _state == State.PATROL:
		_enter_state(State.ALERT)
	_update_visual(0.0)


func _is_player_within(distance: Vector2) -> bool:
	if _player == null or _player.is_dead():
		return false
	var offset: Vector2 = (_player.global_position - global_position).abs()
	return offset.x <= distance.x and offset.y <= distance.y


## False when a solid wall stands between the enemy and the player.
func _has_clear_view() -> bool:
	_sight_check.target_position = _sight_check.to_local(_player.get_center())
	_sight_check.force_raycast_update()
	return not _sight_check.is_colliding()


func _is_blocked_ahead() -> bool:
	if not is_on_floor():
		return false
	if _is_wall_ahead():
		return true
	_ledge_check.force_raycast_update()
	return not _ledge_check.is_colliding()


func _is_wall_ahead() -> bool:
	return is_on_floor() and is_on_wall() and get_wall_normal().x * _facing < 0.0


func _can_drop_to_player() -> bool:
	return follows_off_ledges and _player.global_position.y > global_position.y + FLOOR_TOLERANCE


func _is_on_one_way_platform() -> bool:
	if not is_on_floor():
		return false
	for i: int in get_slide_collision_count():
		var floor_body := get_slide_collision(i).get_collider() as CollisionObject2D
		if floor_body != null and floor_body.get_collision_layer_value(ONE_WAY_PLATFORM_LAYER):
			return true
	return false


func _face_player() -> void:
	var offset: float = _player.global_position.x - global_position.x
	if offset != 0.0:
		_set_facing(signf(offset))


func _set_facing(direction: float) -> void:
	_facing = direction
	_ledge_check.position.x = absf(_ledge_check.position.x) * direction
	_visual.flip_h = direction < 0.0


func _update_visual(delta: float) -> void:
	_visual.set_status(_flash_timer > 0.0, _stagger_immunity_timer > 0.0 and _state != State.DEAD)
	match _state:
		State.WINDUP:
			_visual.show_progress(EnemyVisual.SheetRow.WINDUP, _get_progress(attack.windup))
		State.STRIKE:
			_visual.show_progress(EnemyVisual.SheetRow.STRIKE, _get_progress(attack.active))
		State.RECOVER:
			_visual.show_progress(EnemyVisual.SheetRow.RECOVER, _get_progress(attack.recovery))
		State.STAGGERED:
			_visual.show_progress(EnemyVisual.SheetRow.STAGGER, _get_progress(stagger_duration))
		State.DEAD:
			var elapsed: float = CORPSE_TIME - _state_timer
			_visual.show_progress(EnemyVisual.SheetRow.DEATH, elapsed / COLLAPSE_TIME)
		_:
			if is_zero_approx(velocity.x):
				_visual.show_idle(delta)
			else:
				_visual.show_walk(absf(velocity.x) * delta)


## How far through the current timed state the enemy is, from 0.0 to 1.0.
func _get_progress(duration: float) -> float:
	return 1.0 - _state_timer / duration
