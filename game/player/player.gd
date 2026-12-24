class_name Player
extends CharacterBody2D
## Decides what the player does and moves the body. Jump, Dodge and Combat hold
## the settings and timing of those actions.
##
## Exactly one state controls the player at a time (see State). Distances are in
## pixels, times in seconds.

signal died
signal jumped
signal landed
signal dodged
signal hit_landed(attack: AttackData)
signal hit_taken(attack: AttackData)

enum State { MOVE, DODGE, AIR_DASH, ATTACK, HURT, DEAD, RISE }

## Slower landings, such as stepping off a low ledge, make no sound.
const MIN_LANDING_SPEED: float = 500.0
## How near an attack may bring the player to an enemy, from center to its edge.
const ENEMY_GAP: float = 36.0
const ONE_WAY_PLATFORM_LAYER: int = 2
## How long one-way platforms are ignored after dropping through one.
const DROP_THROUGH_TIME: float = 0.15
## Keeps a slightly lowered analog stick from turning a jump into a drop.
const DROP_INPUT_THRESHOLD: float = 0.5

## From the middle of the picture down to the feet.
const FEET_BELOW_VISUAL: float = 81.0
## How long getting up takes, and how much faster it goes once the player wants to move.
const RISE_TIME: float = 1.9
const RISE_HURRY: float = 3.0
## Lying still for this long cannot be hurried.
const RISE_REST: float = 0.7
const RISE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"jump", &"dodge", &"light_attack", &"heavy_attack"]

@export_group("Run")
@export var max_speed: float = 520.0
@export var ground_acceleration: float = 5200.0
## Used when stopping or turning around on the ground.
@export var ground_deceleration: float = 6500.0
@export var air_acceleration: float = 3400.0
## Used when no direction is held in the air. Lower keeps more momentum.
@export var air_deceleration: float = 1800.0

@export_group("Hurt")
## How long a hit takes control away.
@export_range(0.0, 2.0, 0.01) var hurt_duration: float = 0.25
## Protection after being hit. Includes the time without control.
@export_range(0.0, 5.0, 0.05) var hurt_invulnerability: float = 0.9
## How quickly knockback slows down.
@export var hurt_deceleration: float = 1500.0

var _state: State = State.MOVE
## 1.0 when facing right, -1.0 when facing left.
var _facing: float = 1.0

var _drop_through_timer: float = 0.0
var _hit_stop_timer: float = 0.0
var _hurt_timer: float = 0.0
var _rise_time: float = 0.0

@onready var health: Health = $Health
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var jump: PlayerJump = $Jump
@onready var dodge: PlayerDodge = $Dodge
@onready var combat: PlayerCombat = $Combat


func _ready() -> void:
	combat.hit_landed.connect(_on_hit_landed)
	hurtbox.hit_received.connect(_on_hit_received)


func _physics_process(delta: float) -> void:
	if _hit_stop_timer > delta * 0.5:
		_hit_stop_timer -= delta
		# Zero time passes, but presses made during the freeze are still caught.
		_update_input_timers(0.0)
		return

	_update_input_timers(delta)
	_update_drop_through(delta)
	_update_water()
	if is_on_floor():
		dodge.restore_air_dash()
	match _state:
		State.MOVE:
			_process_move(delta)
		State.DODGE:
			_process_dodge(delta)
		State.AIR_DASH:
			_process_air_dash(delta)
		State.ATTACK:
			_process_attack(delta)
		State.HURT:
			_process_hurt(delta)
		State.DEAD:
			_process_knockback(delta)
		State.RISE:
			_process_rise(delta)
	var was_airborne: bool = not is_on_floor()
	var fall_speed: float = velocity.y
	move_and_slide()
	if was_airborne and is_on_floor() and fall_speed >= MIN_LANDING_SPEED:
		landed.emit()


## Places the player at a room's entrance, ending whatever they were doing.
func enter_room(entrance: Vector2, facing: float) -> void:
	combat.stop()
	if is_dodging() or is_air_dashing():
		dodge.finish()
	dodge.clear_jump_boost()
	_state = State.MOVE
	_hit_stop_timer = 0.0
	jump.clear()
	jump.water = null
	_facing = facing
	velocity = Vector2.ZERO
	global_position = entrance
	reset_physics_interpolation()


## Starts lying on the ground, and gets up.
func rise() -> void:
	_state = State.RISE
	_rise_time = 0.0


## Throws the player upward by a fixed height, whether or not jump is held.
func bounce(height: float) -> void:
	velocity.y = jump.start_bounce(height)


## Middle of the body, in global coordinates.
func get_center() -> Vector2:
	return hurtbox.get_center()


## True when at least half of the body is under water.
func is_in_water() -> bool:
	return jump.water != null


func is_dodging() -> bool:
	return _state == State.DODGE


func is_air_dashing() -> bool:
	return _state == State.AIR_DASH


func is_attacking() -> bool:
	return _state == State.ATTACK


func is_hurt() -> bool:
	return _state == State.HURT


func is_dead() -> bool:
	return _state == State.DEAD


func is_rising() -> bool:
	return _state == State.RISE


func is_invulnerable() -> bool:
	return hurtbox.is_invulnerable()


## 1.0 when facing right, -1.0 when facing left.
func get_facing() -> float:
	return _facing


## How far through the current dodge or air dash the player is, from 0.0 to 1.0.
func get_dodge_progress() -> float:
	return dodge.get_progress()


## How far through the current hit reaction the player is, from 0.0 to 1.0.
func get_hurt_progress() -> float:
	return 1.0 - _hurt_timer / hurt_duration if hurt_duration > 0.0 else 1.0


## How far the player has gotten up, from 0.0 to 1.0.
func get_rise_progress() -> float:
	return _rise_time / RISE_TIME


func _update_input_timers(delta: float) -> void:
	jump.update_input(delta, is_on_floor())
	dodge.update_input(delta)
	combat.update_input(delta)


func _process_move(delta: float) -> void:
	_update_facing()
	if _wants_and_can_dodge():
		_start_dodge()
		return
	_apply_gravity(delta)
	_handle_jump()
	_apply_horizontal_movement(delta)
	if combat.wants_attack():
		_start_attack()


func _process_dodge(delta: float) -> void:
	var is_finished: bool = dodge.advance(delta)
	# Ending at ledges stops a dodge from carrying the player across gaps.
	if is_finished or not is_on_floor():
		_end_dodge()
		_process_move(delta)


func _process_air_dash(delta: float) -> void:
	var is_finished: bool = dodge.advance(delta)
	if is_finished or is_on_floor() or is_on_wall():
		_end_dodge()
		_process_move(delta)


func _process_attack(delta: float) -> void:
	if combat.is_down_attack() and is_on_floor():
		combat.stop()
		_state = State.MOVE
		_process_move(delta)
		return
	if combat.can_cancel_into_dodge(delta) and _wants_and_can_dodge():
		combat.stop()
		_update_facing()
		_start_dodge()
		return
	if combat.can_chain_attack(delta) and combat.wants_attack():
		_update_facing()
		_apply_gravity(delta)
		_start_attack()
		return

	combat.advance(delta)
	if not combat.is_attacking():
		_state = State.MOVE
		_process_move(delta)
		return

	# Grounded attacks plant the player; airborne ones keep air control.
	_apply_gravity(delta)
	if is_on_floor() and velocity.y >= 0.0:
		velocity.x = move_toward(velocity.x, 0.0, ground_deceleration * delta)
		_stop_before_enemy()
	else:
		_apply_horizontal_movement(delta)


func _start_attack() -> void:
	_state = State.ATTACK
	var is_airborne: bool = not is_on_floor() or velocity.y < 0.0
	combat.start(_facing, is_airborne)
	if is_airborne:
		return
	# Speed that ground deceleration turns into roughly the step distance.
	var step_speed: float = sqrt(2.0 * ground_deceleration * combat.get_step_distance())
	velocity.x = _facing * maxf(velocity.x * _facing, step_speed)
	_stop_before_enemy()


## Keeps an attack's own movement from running into the enemy it is aimed at.
func _stop_before_enemy() -> void:
	# Looks one tick ahead, so fast lunges stop in time too.
	var distance: float = ENEMY_GAP + absf(velocity.x) * get_physics_process_delta_time()
	if velocity.x * _facing > 0.0 and combat.is_enemy_ahead(_facing, distance):
		velocity.x = 0.0


func _process_hurt(delta: float) -> void:
	_hurt_timer -= delta
	if _hurt_timer < delta * 0.5:
		_state = State.MOVE
		_process_move(delta)
		return
	_process_knockback(delta)


func _process_rise(delta: float) -> void:
	var is_hurried: bool = _rise_time >= RISE_REST and RISE_ACTIONS.any(Input.is_action_pressed)
	_rise_time += delta * (RISE_HURRY if is_hurried else 1.0)
	if _rise_time >= RISE_TIME:
		_state = State.MOVE
		_process_move(delta)
		return
	_apply_gravity(delta)
	velocity.x = 0.0


func _process_knockback(delta: float) -> void:
	_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, 0.0, hurt_deceleration * delta)


func _on_hit_received(attack: AttackData, direction: float) -> void:
	combat.stop()
	if is_dodging() or is_air_dashing():
		dodge.finish()
	dodge.clear_jump_boost()
	jump.clear_coyote()
	_hit_stop_timer = attack.hit_stop
	velocity = Vector2(attack.knockback.x * direction, attack.knockback.y)
	hit_taken.emit(attack)

	if health.is_depleted():
		_state = State.DEAD
		died.emit()
		return
	_state = State.HURT
	_hurt_timer = hurt_duration
	hurtbox.grant_invulnerability(hurt_invulnerability)


func _on_hit_landed(attack: AttackData) -> void:
	_hit_stop_timer = attack.hit_stop
	hit_landed.emit(attack)


func _wants_and_can_dodge() -> bool:
	if not dodge.wants_dodge():
		return false
	var is_airborne: bool = not is_on_floor()
	# Just above the ground, keep the press for a protected dodge after landing.
	if is_airborne and _is_about_to_land():
		return false
	return dodge.can_start(is_airborne)


func _is_about_to_land() -> bool:
	if velocity.y <= 0.0:
		return false
	return test_move(global_transform, Vector2.DOWN * velocity.y * dodge.dodge_buffer_time)


func _start_dodge() -> void:
	var is_airborne: bool = not is_on_floor()
	_state = State.AIR_DASH if is_airborne else State.DODGE
	velocity = Vector2(_facing * dodge.start(is_airborne), 0.0)
	# Only ground dodges protect. Air dashes can always be punished.
	if not is_airborne:
		hurtbox.grant_invulnerability(dodge.dodge_invulnerability)
	dodged.emit()


func _end_dodge() -> void:
	_state = State.MOVE
	dodge.finish()
	velocity.x = clampf(velocity.x, -max_speed, max_speed)


func _update_facing() -> void:
	var direction: float = Input.get_axis("move_left", "move_right")
	if direction == 0.0:
		return
	if signf(direction) != _facing:
		# Turning around gives up the momentum from a dodge.
		dodge.clear_jump_boost()
	_facing = signf(direction)


func _update_drop_through(delta: float) -> void:
	if _drop_through_timer <= 0.0:
		return
	_drop_through_timer -= delta
	if _drop_through_timer <= 0.0:
		set_collision_mask_value(ONE_WAY_PLATFORM_LAYER, true)


func _update_water() -> void:
	jump.water = Water.at(self, get_center())


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = jump.apply_gravity(velocity.y, not (is_hurt() or is_dead()), delta)


func _handle_jump() -> void:
	if not (jump.wants_jump() and jump.can_jump(is_on_floor())):
		return

	var wants_drop: bool = Input.get_action_strength("move_down") > DROP_INPUT_THRESHOLD
	if not (wants_drop and is_on_floor() and _try_drop_through()):
		velocity.y = jump.get_jump_velocity()
		jumped.emit()
		if dodge.has_jump_boost():
			velocity.x = _facing * dodge.dodge_jump_speed
	jump.clear()
	dodge.clear_jump_boost()


## Starts falling through a one-way platform. Returns false on solid ground.
func _try_drop_through() -> bool:
	set_collision_mask_value(ONE_WAY_PLATFORM_LAYER, false)
	var is_on_solid_ground: bool = test_move(global_transform, Vector2.DOWN * 2.0)
	if is_on_solid_ground:
		set_collision_mask_value(ONE_WAY_PLATFORM_LAYER, true)
		return false
	_drop_through_timer = DROP_THROUGH_TIME
	return true


func _apply_horizontal_movement(delta: float) -> void:
	var direction: float = Input.get_axis("move_left", "move_right")
	var is_boosted: bool = direction * velocity.x > 0.0 and absf(velocity.x) > max_speed
	# is_on_floor() is still true on the tick a jump starts, so check velocity too.
	var is_airborne: bool = not is_on_floor() or velocity.y < 0.0
	var rate: float
	var top_speed: float = max_speed * (jump.water.speed_scale if is_in_water() else 1.0)
	if is_boosted and is_airborne and not is_in_water():
		rate = dodge.dodge_jump_slowdown
	elif is_on_floor():
		var is_speeding_up: bool = direction != 0.0 and direction * velocity.x >= 0.0
		rate = ground_acceleration if is_speeding_up else ground_deceleration
	else:
		rate = air_acceleration if direction != 0.0 else air_deceleration
	velocity.x = move_toward(velocity.x, direction * top_speed, rate * delta)
