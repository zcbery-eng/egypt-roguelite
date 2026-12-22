class_name PlayerCombat
extends Node2D
## Runs the player's attacks: input, timing and hits.
##
## Player decides when an attack may start or be interrupted and how the player
## moves during it. This node only advances the attack itself.

## Emitted when an attack starts being able to hit, whether or not it does.
signal swung(attack: AttackData)
signal hit_landed(attack: AttackData)
signal weapon_changed

enum Phase { NONE, WINDUP, ACTIVE, RECOVERY }

## How far down must be held for a downward attack.
const DOWN_INPUT_THRESHOLD: float = 0.5

@export var weapon: WeaponData
## How long an attack press is remembered while the player is busy.
@export_range(0.0, 0.5, 0.01) var attack_buffer_time: float = 0.15
## How long after a light attack ends the combo can still continue.
@export_range(0.0, 1.0, 0.01) var combo_window: float = 0.25

## Used once in place of the weapon's next heavy attack, if set.
var next_heavy: AttackData
## Applies to everything that strikes for the player.
var damage_bonuses := DamageBonuses.new()

var _phase: Phase = Phase.NONE
var _phase_timer: float = 0.0
var _phase_duration: float = 0.0
var _attack: AttackData
var _is_heavy_buffered: bool = false
var _is_down_buffered: bool = false
var _buffer_timer: float = 0.0
## Index of the next light attack in the weapon's combo.
var _combo_step: int = 0
var _combo_timer: float = 0.0

@onready var _hitbox: Hitbox = $Hitbox
@onready var _enemy_check: RayCast2D = $EnemyCheck


func _ready() -> void:
	_hitbox.bonuses = damage_bonuses


func equip(new_weapon: WeaponData) -> void:
	stop()
	next_heavy = null
	weapon = new_weapon
	weapon_changed.emit()


func update_input(delta: float) -> void:
	_buffer_timer = maxf(_buffer_timer - delta, 0.0)
	if not is_attacking():
		_combo_timer = maxf(_combo_timer - delta, 0.0)
		if _combo_timer <= 0.0:
			_combo_step = 0
	if Input.is_action_just_pressed("heavy_attack"):
		_buffer_attack(true)
	elif Input.is_action_just_pressed("light_attack"):
		_buffer_attack(false)


func wants_attack() -> bool:
	return _buffer_timer > 0.0


func is_attacking() -> bool:
	return _phase != Phase.NONE


func can_cancel_into_dodge(delta: float) -> bool:
	return is_attacking() and _has_recovered_for(_attack.dodge_cancel_delay, delta)


func can_chain_attack(delta: float) -> bool:
	return is_attacking() and _has_recovered_for(_attack.chain_delay, delta)


func get_step_distance() -> float:
	return _attack.step_distance


## True when an enemy is closer than this, measured from the player's center.
func is_enemy_ahead(direction: float, distance: float) -> bool:
	_enemy_check.target_position.x = distance * direction
	_enemy_check.force_raycast_update()
	return _enemy_check.is_colliding()


func get_phase() -> Phase:
	return _phase


## How far through the current phase the attack is, from 0.0 to 1.0.
func get_phase_progress() -> float:
	return 1.0 - _phase_timer / _phase_duration if _phase_duration > 0.0 else 1.0


func get_animation() -> StringName:
	return _attack.animation


## True during the airborne attack that strikes below the player.
func is_down_attack() -> bool:
	return is_attacking() and _attack == weapon.down_attack


## Starts the buffered attack. Direction is 1.0 for right, -1.0 for left.
func start(direction: float, is_airborne: bool) -> void:
	if _is_heavy_buffered:
		_attack = next_heavy if next_heavy != null else weapon.heavy_attack
		next_heavy = null
		_combo_step = 0
	elif _is_down_buffered and is_airborne and weapon.down_attack != null:
		_attack = weapon.down_attack
		_combo_step = 0
	else:
		_attack = weapon.light_combo[_combo_step]
		_combo_step = (_combo_step + 1) % weapon.light_combo.size()
	_buffer_timer = 0.0
	_hitbox.begin_swing(_attack, direction)
	_enter_phase(Phase.WINDUP, _attack.windup)


func advance(delta: float) -> void:
	_phase_timer -= delta
	# Half a tick of tolerance rounds each phase to the nearest whole tick.
	if _phase_timer < delta * 0.5:
		match _phase:
			Phase.WINDUP:
				_enter_phase(Phase.ACTIVE, _attack.active)
				swung.emit(_attack)
			Phase.ACTIVE:
				_enter_phase(Phase.RECOVERY, _attack.recovery)
			Phase.RECOVERY:
				_enter_phase(Phase.NONE, 0.0)
				_combo_timer = combo_window
	if _phase == Phase.ACTIVE and _hitbox.strike():
		hit_landed.emit(_attack)


## Interrupts the attack and ends the combo.
func stop() -> void:
	_enter_phase(Phase.NONE, 0.0)
	_combo_step = 0


func _has_recovered_for(duration: float, delta: float) -> bool:
	if _phase != Phase.RECOVERY:
		return false
	return _attack.recovery - _phase_timer > duration - delta * 0.5


func _buffer_attack(is_heavy: bool) -> void:
	_is_heavy_buffered = is_heavy
	_is_down_buffered = Input.get_action_strength("move_down") > DOWN_INPUT_THRESHOLD
	# At least one tick, so a press still works with buffering set to zero.
	_buffer_timer = maxf(attack_buffer_time, get_physics_process_delta_time())


func _enter_phase(phase: Phase, duration: float) -> void:
	_phase = phase
	_phase_timer = duration
	_phase_duration = duration
