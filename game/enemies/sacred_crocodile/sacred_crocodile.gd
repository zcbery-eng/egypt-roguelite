class_name SacredCrocodile
extends CharacterBody2D
## Petsuchos, the giant crocodile sacred to Sobek. The water decides how it fights.
##
## In low water it charges across the hall and back until a wall dazes it, which is
## when the ledges are safest. Between charges it bites, and whips its tail at
## whoever is behind it. In high water it swims, and surges at players in the water.
## In both it leaps from below, but only at players above it: on a ledge, or out of
## the high water. Below half health it is faster, charges once more and leaps twice.
##
## Its eyes glow red before every attack. It never staggers: the pause after an
## attack is the time to hit it, and it is harmless to touch until its next warning
## has been seen.

signal woke
## It has dropped to half health.
signal enraged
signal died

enum State {
	WAITING, WAKING, REST, BITE_WINDUP, BITE, TAIL_WINDUP, TAIL, CHARGE_WINDUP, CHARGE,
	APPROACH, LEAP_WINDUP, LEAP, SURGE_WINDUP, SURGE, RECOVER, DAZED, ROARING, DYING,
}
enum Move { BITE, TAIL, CHARGE, LEAP, SURGE }

const GRAVITY: float = 3000.0
const FLASH_TIME: float = 0.1
const WAKE_TIME: float = 1.3
const ROAR_TIME: float = 1.5
const DEATH_TIME: float = 3.0
## Share of its death after which it fades away.
const DEATH_FADE: float = 0.65
const DECELERATION: float = 5000.0
const SWIM_ACCELERATION: float = 2400.0
const IDLE_FRAME_TIME: float = 0.22
const STRIDE: float = 34.0
## Close enough beneath the player to leap.
## How long a warning lasts before touching it hurts, so players can step back.
const CONTACT_GRACE: float = 0.3
const LEAP_ALIGNMENT: float = 24.0
const MAX_APPROACH_TIME: float = 1.6
const RIPPLE_TIME: float = 0.18
## A player this far above its feet is on a ledge.
const LEDGE_HEIGHT: float = 130.0

@export var display_name: String = "Petsuchos"
@export var wake_distance: float = 950.0
@export var bite: AttackData
@export var tail: AttackData
@export var charge: AttackData
@export var leap: AttackData
@export var surge: AttackData
## Touching its body.
@export var contact: AttackData
@export var ankhs: int = 60
@export var roar_sound: AudioStream
@export var dive_sound: AudioStream
@export var land_sound: AudioStream
@export var death_sound: AudioStream

@export_group("Behaviour")
@export var rest_time: float = 0.9
## The same in low water, where it gives players less peace.
@export var ground_rest_time: float = 0.6
## Below half health, every time divides by this.
@export var second_phase_speed: float = 1.2
@export var walk_speed: float = 240.0
## It comes closer than this only by attacking.
@export var spacing: float = 330.0
## Closer than this, it may bite, or whip its tail if the player is behind it.
@export var bite_range: float = 400.0
@export var charge_speed: float = 1200.0
## Times it turns at a wall and charges back. One more below half health.
@export var charge_returns: int = 1
## After a charge it runs up to a distant player for at most this long, instead of
## charging again from afar, where nobody could reach it while it is dazed.
@export var chase_time: float = 2.5
## In low water, at most this many other attacks come between charges.
@export var max_between_charges: int = 2
@export var dazed_time: float = 2.0
@export var surge_speed: float = 1150.0
## How fast it gets beneath the player before a leap.
@export var approach_speed: float = 700.0
## How high a leap carries its feet above the floor.
@export var leap_height: float = 470.0
## How far its feet hang below the surface. Its back stays above it.
@export var float_depth: float = 75.0
@export var float_speed: float = 420.0
## How long it lies there when the water leaves it behind.
@export var beached_time: float = 1.5
## Warning before every further charge or leap in a row.
@export var chain_windup: float = 0.5

var is_second_phase: bool = false
var _state: State = State.WAITING
var _state_timer: float = 0.0
var _state_duration: float = 1.0
var _hit_stop_timer: float = 0.0
var _flash_timer: float = 0.0
var _ripple_timer: float = 0.0
var _facing: float = -1.0
var _move: Move = Move.BITE
var _last_move: Move = Move.CHARGE
## How many more charges or leaps follow the current one.
var _follow_ups: int = 0
var _moves_since_charge: int = 0
var _idle_time: float = 0.0
var _distance_moved: float = 0.0
## The water it swims in, or null when the water is too low.
var _water: Water
var _player: Player

@onready var health: Health = $Health
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _hurtbox_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var _hitbox: Hitbox = $Hitbox
@onready var _contact_hitbox: Hitbox = $ContactHitbox
@onready var _visual: SacredCrocodileVisual = $Visual
@onready var _boss_bar: BossBar = $BossBar
@onready var _floor_y: float = global_position.y
@onready var _lying: Transform2D = _hurtbox_shape.transform
@onready var _upright := Transform2D(PI / 2.0, Vector2(0.0, -198.0))


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	_hurtbox.hit_received.connect(_on_hit_received)
	_boss_bar.title = display_name
	_contact_hitbox.begin_swing(contact, 1.0)
	_set_facing(_facing)
	_update_visual(0.0)


func _physics_process(delta: float) -> void:
	if _hit_stop_timer > delta * 0.5:
		_hit_stop_timer -= delta
		return
	_flash_timer = maxf(_flash_timer - delta, 0.0)
	_state_timer -= delta
	_update_water()
	_process_state(delta)
	_strike()
	_move_vertically(delta)
	move_and_slide()
	_distance_moved += absf(velocity.x) * delta
	_update_visual(delta)


func get_state() -> State:
	return _state


func is_swimming() -> bool:
	return _water != null


func _update_water() -> void:
	var was_swimming: bool = is_swimming()
	# Measured from the floor up, so leaping out of the water does not count.
	_water = Water.at(self, Vector2(global_position.x, _floor_y - float_depth))
	if was_swimming and not is_swimming() and _state == State.REST:
		_enter_state(State.RECOVER, beached_time)


func _move_vertically(delta: float) -> void:
	if _state == State.LEAP or not is_swimming():
		velocity.y += GRAVITY * delta
		return
	var target: float = _get_float_height()
	match _state:
		State.APPROACH, State.LEAP_WINDUP, State.CHARGE_WINDUP, State.CHARGE:
			target = _floor_y
		State.SURGE_WINDUP:
			# Level with the player, as far as the water reaches.
			target = clampf(_player.global_position.y, target, _floor_y)
		State.SURGE:
			target = global_position.y
	velocity.y = clampf((target - global_position.y) / delta, -float_speed, float_speed)


## Feet height while floating, or standing where the water is too shallow for that.
func _get_float_height() -> float:
	return minf(_water.global_position.y + float_depth, _floor_y)


func _process_state(delta: float) -> void:
	# Half a tick of tolerance rounds to the nearest whole tick.
	var is_done: bool = _state_timer < delta * 0.5
	match _state:
		State.WAITING:
			if _player != null and not _player.is_dead() and absf(_player.global_position.x - global_position.x) < wake_distance:
				_enter_state(State.WAKING)
		State.REST:
			if is_done and _wants_to_chase():
				_face_player()
				velocity.x = _facing * approach_speed
			else:
				_process_rest(delta)
				if is_done and not _player.is_dead():
					_start_move(_pick_move())
		State.CHARGE:
			velocity.x = _facing * charge_speed
			if is_on_wall() and get_wall_normal().x * _facing < 0.0:
				_hit_wall()
		State.SURGE:
			if is_done or (is_on_wall() and get_wall_normal().x * _facing < 0.0):
				_enter_state(State.RECOVER)
		State.APPROACH:
			_process_approach(is_done)
		State.LEAP:
			_process_leap()
		_:
			velocity.x = move_toward(velocity.x, 0.0, DECELERATION * delta)
			_ripple(delta)
			if is_done:
				_finish_timed_state()


func _finish_timed_state() -> void:
	match _state:
		State.WAKING, State.ROARING, State.RECOVER, State.DAZED:
			_enter_state(State.REST)
		State.BITE_WINDUP:
			_enter_state(State.BITE)
		State.TAIL_WINDUP:
			_enter_state(State.TAIL)
		State.CHARGE_WINDUP:
			_enter_state(State.CHARGE)
		State.LEAP_WINDUP:
			_enter_state(State.LEAP)
		State.SURGE_WINDUP:
			_enter_state(State.SURGE)
		State.BITE, State.TAIL:
			_enter_state(State.RECOVER)
		State.DYING:
			queue_free()


## Duration is the state's length; zero uses its usual one.
func _enter_state(state: State, duration: float = 0.0) -> void:
	_state = state
	match state:
		State.WAKING:
			duration = WAKE_TIME
			_roar()
			_boss_bar.show()
			woke.emit()
		State.REST:
			duration = _scaled(rest_time if is_swimming() else ground_rest_time)
		State.BITE:
			duration = bite.active
			_hitbox.begin_swing(bite, _facing)
		State.TAIL:
			duration = tail.active
			_hitbox.begin_swing(tail, -_facing)
		State.CHARGE:
			_hitbox.begin_swing(charge, _facing)
		State.APPROACH:
			duration = MAX_APPROACH_TIME
			SoundEffect.play_from(self, dive_sound)
		State.LEAP:
			velocity = Vector2(0.0, -sqrt(2.0 * GRAVITY * leap_height))
			_hitbox.begin_swing(leap, _facing)
			_hurtbox_shape.transform = _upright
			_splash()
		State.SURGE:
			duration = surge.active
			velocity.x = _facing * surge_speed
			_hitbox.begin_swing(surge, _facing)
			_splash()
		State.RECOVER:
			if duration == 0.0:
				duration = _scaled(_get_attack().recovery)
		State.DAZED:
			duration = _scaled(dazed_time)
		State.ROARING:
			duration = ROAR_TIME
			_hurtbox.grant_invulnerability(ROAR_TIME)
			_face_player()
			_roar()
		State.DYING:
			duration = DEATH_TIME
	_state_duration = maxf(duration, 0.01)
	_state_timer = _state_duration


## Turns only when it attacks, which gives players time to hit it from behind.
func _process_rest(delta: float) -> void:
	var ahead: float = _get_distance_ahead()
	if is_swimming():
		if absf(ahead) > spacing:
			_face_player()
		var speed: float = _facing * walk_speed if absf(ahead) > spacing else 0.0
		velocity.x = move_toward(velocity.x, speed, SWIM_ACCELERATION * delta)
	else:
		velocity.x = _facing * walk_speed if ahead > spacing else 0.0


func _wants_to_chase() -> bool:
	return (
		_last_move == Move.CHARGE and _state_timer > -chase_time
		and not is_swimming() and not _player.is_dead() and not _is_player_above()
		and absf(_get_distance_ahead()) >= bite_range
	)


func _pick_move() -> Move:
	var ahead: float = _get_distance_ahead()
	# Jumping beside it does not count as being above it.
	var is_leap_target: bool = _is_player_above() and _player.is_on_floor()
	if is_swimming():
		return Move.LEAP if is_leap_target else Move.SURGE
	# Also at players on ledges, who are safe there and can strike while it is dazed.
	if _moves_since_charge >= max_between_charges:
		return Move.CHARGE
	if is_leap_target:
		return Move.LEAP
	if absf(ahead) >= bite_range:
		return Move.CHARGE
	var options: Array[Move] = [Move.CHARGE, Move.TAIL if ahead < 0.0 else Move.BITE]
	options = options.filter(func(move: Move) -> bool: return move != _last_move)
	return options.pick_random()


## On a ledge or, when the water is high, out of it.
func _is_player_above() -> bool:
	if is_swimming():
		return not _player.is_in_water()
	return _player.global_position.y < _floor_y - LEDGE_HEIGHT


func _start_move(move: Move) -> void:
	_move = move
	_last_move = move
	_moves_since_charge = 0 if move == Move.CHARGE else _moves_since_charge + 1
	match move:
		Move.CHARGE:
			_follow_ups = charge_returns + int(is_second_phase)
		Move.LEAP:
			_follow_ups = int(is_second_phase)
		_:
			_follow_ups = 0
	if move != Move.TAIL:
		_face_player()
	match move:
		Move.BITE:
			_enter_state(State.BITE_WINDUP, _scaled(bite.windup))
		Move.TAIL:
			_enter_state(State.TAIL_WINDUP, _scaled(tail.windup))
		Move.CHARGE:
			_enter_state(State.CHARGE_WINDUP, _scaled(charge.windup))
		Move.LEAP:
			_enter_state(State.APPROACH)
		Move.SURGE:
			_enter_state(State.SURGE_WINDUP, _scaled(surge.windup))


func _hit_wall() -> void:
	SoundEffect.play_from(self, land_sound)
	_shake(charge.screen_shake)
	velocity.x = 0.0
	# Rising water ends it early.
	if _follow_ups > 0 and not is_swimming():
		_follow_ups -= 1
		_set_facing(-_facing)
		_enter_state(State.CHARGE_WINDUP, chain_windup)
	else:
		_enter_state(State.DAZED)


func _process_approach(is_done: bool) -> void:
	var is_second_leap: bool = is_second_phase and _follow_ups == 0
	if not _is_player_above():
		# The player came down before it was ready.
		if is_second_leap:
			_enter_state(State.RECOVER)
		else:
			_start_move(_pick_move())
		return
	var offset: float = _player.global_position.x - global_position.x
	if is_done or absf(offset) < LEAP_ALIGNMENT or (is_on_wall() and get_wall_normal().x * offset < 0.0):
		velocity.x = 0.0
		_enter_state(State.LEAP_WINDUP, chain_windup if is_second_leap else _scaled(leap.windup))
		return
	_set_facing(signf(offset))
	velocity.x = signf(offset) * approach_speed


func _process_leap() -> void:
	if velocity.y < 0.0:
		return
	_hurtbox_shape.transform = _lying
	var is_down: bool = is_on_floor()
	if is_swimming() and global_position.y >= _get_float_height():
		is_down = true
	if not is_down:
		return
	velocity.y = 0.0
	_splash()
	SoundEffect.play_from(self, land_sound)
	_shake(leap.screen_shake)
	if _follow_ups > 0 and not _player.is_dead() and _is_player_above():
		_follow_ups -= 1
		_enter_state(State.APPROACH)
	else:
		_enter_state(State.RECOVER)


func _strike() -> void:
	var hit: AttackData = null
	# A leap only bites on the way up.
	if _state in [State.BITE, State.TAIL, State.CHARGE, State.SURGE] or (_state == State.LEAP and velocity.y < 0.0):
		if _hitbox.strike():
			hit = _get_attack()
	elif _hurts_to_touch() and _contact_hitbox.strike():
		hit = contact
	if hit != null:
		_hit_stop_timer = hit.hit_stop


func _hurts_to_touch() -> bool:
	return (
		_state in [State.BITE_WINDUP, State.TAIL_WINDUP, State.CHARGE_WINDUP, State.SURGE_WINDUP]
		and _state_duration - _state_timer >= CONTACT_GRACE
	)


func _get_attack() -> AttackData:
	return [bite, tail, charge, leap, surge][_move]


func _on_hit_received(hit: AttackData, _direction: float) -> void:
	_hit_stop_timer = hit.hit_stop
	_flash_timer = FLASH_TIME
	if health.is_depleted():
		_die()
	elif _state == State.WAITING:
		_enter_state(State.WAKING)
	elif not is_second_phase and health.current * 2 <= health.max_health:
		is_second_phase = true
		_follow_ups = 0
		_hurtbox_shape.transform = _lying
		_enter_state(State.ROARING)
		enraged.emit()


func _die() -> void:
	_hurtbox_shape.transform = _lying
	_enter_state(State.DYING)
	SoundEffect.play_from(self, death_sound)
	_shake(12.0)
	_boss_bar.hide()
	died.emit()


## The water stirs above it while it lies in wait to leap.
func _ripple(delta: float) -> void:
	_ripple_timer -= delta
	if _state == State.LEAP_WINDUP and _ripple_timer <= 0.0:
		_ripple_timer = RIPPLE_TIME
		if is_swimming():
			_water.splash(global_position.x)
		else:
			_shake(3.0)


func _splash() -> void:
	if is_swimming():
		_water.splash(global_position.x)


func _roar() -> void:
	SoundEffect.play_from(self, roar_sound)
	_shake(9.0)


## Negative when the player is behind it.
func _get_distance_ahead() -> float:
	return (_player.global_position.x - global_position.x) * _facing


func _scaled(duration: float) -> float:
	return duration / second_phase_speed if is_second_phase else duration


func _face_player() -> void:
	var offset: float = _player.global_position.x - global_position.x
	if absf(offset) > 1.0:
		_set_facing(signf(offset))


func _set_facing(direction: float) -> void:
	_facing = direction
	_visual.flip_h = direction < 0.0


func _shake(strength: float) -> void:
	var camera := get_viewport().get_camera_2d() as FollowCamera
	if camera != null:
		camera.shake(strength)


func _update_visual(delta: float) -> void:
	(_visual.material as ShaderMaterial).set_shader_parameter("is_flashing", _flash_timer > 0.0)
	_idle_time += delta
	var progress: float = 1.0 - _state_timer / _state_duration
	var idle: int = int(_idle_time / IDLE_FRAME_TIME)
	var steps: int = int(_distance_moved / STRIDE)
	match _state:
		State.WAITING:
			_visual.show_frame(&"sleep", idle / 3)
		State.REST:
			if is_swimming():
				_visual.show_frame(&"swim", idle)
			elif is_zero_approx(velocity.x):
				_visual.show_frame(&"idle", idle)
			else:
				_visual.show_frame(&"walk", steps)
		State.APPROACH:
			_visual.show_frame(&"swim" if is_swimming() else &"walk", steps)
		State.BITE_WINDUP:
			_visual.show_progress(&"bite_windup", progress * 1.5)
		State.BITE:
			_visual.show_progress(&"bite", progress)
		State.TAIL_WINDUP:
			_visual.show_progress(&"tail_windup", progress * 1.5)
		State.TAIL:
			_visual.show_progress(&"tail", progress)
		State.CHARGE_WINDUP, State.SURGE_WINDUP:
			_visual.show_progress(&"charge_windup", progress * 1.5)
		State.CHARGE:
			_visual.show_frame(&"charge", steps)
		State.LEAP_WINDUP:
			_visual.show_progress(&"leap_windup", progress * 1.5)
		State.LEAP:
			if velocity.y < 0.0:
				_visual.show_frame(&"leap", idle)
			else:
				_visual.show_progress(&"fall", velocity.y / 1000.0)
		State.SURGE:
			_visual.show_frame(&"surge", steps)
		State.RECOVER:
			_visual.show_frame(&"recover", idle)
		State.DAZED:
			_visual.show_frame(&"dazed", idle)
		State.WAKING, State.ROARING:
			_visual.show_progress(&"roar", progress * 1.3)
		State.DYING:
			_visual.show_progress(&"death", progress * 3.0)
			modulate.a = clampf((1.0 - progress) / (1.0 - DEATH_FADE), 0.0, 1.0)
	# An attack is drawn in front of whoever it hits.
	_visual.z_index = 1 if _state in [State.BITE, State.TAIL, State.CHARGE, State.LEAP, State.SURGE] else 0
