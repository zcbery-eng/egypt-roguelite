class_name Anubis
extends CharacterBody2D
## A swift duelist who tests whether the player is worthy. He sweeps, thrusts, and
## steps through shadow to strike from behind or above. Below half health he moves
## faster, chains his attacks and is joined by his shadow.
##
## His blade glows red before every strike. He never staggers: the pause after
## each chain is the time to hit him, and he is harmless to touch during it.
## Defeated, he kneels and yields. He does not die.

signal woke
## The player has passed the test. Rooms and runs count it like a defeat.
signal died

enum State {
	WAITING, WAKING, REST, SWEEP_WINDUP, SWEEP, THRUST_WINDUP, THRUST,
	VANISHED, HANG, PLUNGE, RECOVER, JUDGING, YIELDED,
}
## What a chain is made of. BACK_SWEEP follows a sweep, AMBUSH is a sweep from
## behind the player, and PLUNGE comes from above.
enum Move { SWEEP, BACK_SWEEP, THRUST, AMBUSH, PLUNGE }

const GRAVITY: float = 3000.0
const FLASH_TIME: float = 0.1
const WAKE_TIME: float = 1.0
const JUDGE_TIME: float = 1.6
const YIELD_TIME: float = 3.6
## Share of the yield after which he fades away.
const YIELD_FADE: float = 0.7
const THRUST_DECELERATION: float = 9000.0
const IDLE_FRAME_TIME: float = 0.2
const WALK_FRAME_DISTANCE: float = 30.0
## Space kept between him and walls or ceilings when he reappears.
const CLEARANCE: float = 20.0
const WORLD_MASK: int = 1

@export var display_name: String = "Anubis"
@export var wake_distance: float = 900.0
@export var sweep: AttackData
@export var thrust: AttackData
@export var plunge: AttackData
## Touching his body.
@export var contact: AttackData
@export var shadow_scene: PackedScene
@export var smoke_scene: PackedScene
@export var ankhs: int = 60
@export var wake_sound: AudioStream
@export var vanish_sound: AudioStream
@export var appear_sound: AudioStream
@export var land_sound: AudioStream
@export var yield_sound: AudioStream

@export_group("Behaviour")
@export var rest_time: float = 0.8
## Below half health, every time divides by this.
@export var second_phase_speed: float = 1.2
@export var walk_speed: float = 190.0
## He walks closer than this only by attacking.
@export var spacing: float = 280.0
## Closer than this, he may sweep.
@export var sweep_range: float = 300.0
## Closer than this, he may thrust.
@export var thrust_range: float = 700.0
@export var thrust_speed: float = 1500.0
@export var vanish_time: float = 0.35
## How far behind the player he reappears.
@export var ambush_distance: float = 170.0
## How long an ambush warns, since it comes from behind.
@export var ambush_windup: float = 0.55
## How far above the player's feet he hangs before a plunge.
@export var plunge_height: float = 430.0
@export var hang_time: float = 0.5
@export var fall_speed: float = 1900.0
## Warning before strikes that follow another in the same chain.
@export var chain_windup: float = 0.4
## How long after his own warning begins that his shadow's does.
## Long enough to land from one jump and make another.
@export var shadow_delay: float = 0.8
## How far from the player a thrusting shadow appears.
@export var shadow_distance: float = 420.0

var is_second_phase: bool = false
var _state: State = State.WAITING
var _state_timer: float = 0.0
var _state_duration: float = 1.0
var _hit_stop_timer: float = 0.0
var _flash_timer: float = 0.0
var _facing: float = -1.0
var _chain: Array[Move] = []
var _move: Move = Move.SWEEP
## The first move of the last chain, so that no chain comes twice in a row.
var _last_opener: Move = Move.PLUNGE
## Counts down to a shadow of the current attack. Zero when none is due.
var _shadow_timer: float = 0.0
var _shadow: AnubisShadow
var _idle_time: float = 0.0
var _walk_distance: float = 0.0
var _player: Player

@onready var health: Health = $Health
@onready var _body_shape: CollisionShape2D = $CollisionShape2D
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _hitbox: Hitbox = $Hitbox
@onready var _contact_hitbox: Hitbox = $ContactHitbox
@onready var _visual: AnubisVisual = $Visual
@onready var _words: Label = $Words
@onready var _boss_bar: BossBar = $BossBar
@onready var _floor_y: float = global_position.y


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
	_update_shadow(delta)
	_process_state(delta)
	_strike()
	if _state != State.VANISHED:
		_fall(delta)
		move_and_slide()
	_update_visual(delta)


func is_awake() -> bool:
	return _state not in [State.WAITING, State.YIELDED]


func get_state() -> State:
	return _state


func _fall(delta: float) -> void:
	match _state:
		State.HANG:
			velocity = Vector2.ZERO
		State.PLUNGE:
			velocity = Vector2(0.0, fall_speed)
		_:
			velocity.y += GRAVITY * delta


func _process_state(delta: float) -> void:
	# Half a tick of tolerance rounds to the nearest whole tick.
	var is_done: bool = _state_timer < delta * 0.5
	match _state:
		State.WAITING:
			if _player != null and not _player.is_dead() and absf(_player.global_position.x - global_position.x) < wake_distance:
				_enter_state(State.WAKING)
		State.REST:
			_process_rest()
			if is_done and not _player.is_dead():
				_start_chain()
		State.PLUNGE:
			if is_on_floor():
				_land()
		State.THRUST:
			if is_done:
				_next_move()
		_:
			velocity.x = move_toward(velocity.x, 0.0, THRUST_DECELERATION * delta)
			if is_done:
				_finish_timed_state()


func _finish_timed_state() -> void:
	match _state:
		State.WAKING, State.JUDGING:
			_enter_state(State.REST)
		State.RECOVER:
			# Harmless until his shadow is done, so the two never overlap.
			if not _is_shadow_out():
				_enter_state(State.REST)
		State.SWEEP_WINDUP:
			_enter_state(State.SWEEP)
		State.SWEEP:
			_next_move()
		State.THRUST_WINDUP:
			_enter_state(State.THRUST)
		State.VANISHED:
			_reappear()
		State.HANG:
			_enter_state(State.PLUNGE)
		State.YIELDED:
			queue_free()


## Duration is the state's length; zero uses its usual one.
func _enter_state(state: State, duration: float = 0.0) -> void:
	_state = state
	match state:
		State.WAKING:
			duration = WAKE_TIME
			_face_player()
			SoundEffect.play_from(self, wake_sound)
			_boss_bar.show()
			woke.emit()
		State.REST:
			duration = _scaled(rest_time)
		State.SWEEP:
			duration = sweep.active
			_hitbox.begin_swing(sweep, _facing)
		State.THRUST:
			duration = thrust.active
			velocity.x = _facing * thrust_speed
			_hitbox.begin_swing(thrust, _facing)
		State.VANISHED:
			duration = _scaled(vanish_time)
			velocity = Vector2.ZERO
			SoundEffect.play_from(self, vanish_sound)
			_leave_smoke()
			# Away in the shadows he can be neither seen nor hit.
			_hurtbox.grant_invulnerability(duration)
			_visual.hide()
		State.HANG:
			duration = _scaled(hang_time)
		State.PLUNGE:
			duration = 2.0
			_hitbox.begin_swing(plunge, _facing)
		State.RECOVER:
			duration = _scaled(_get_attack().recovery)
		State.JUDGING:
			duration = JUDGE_TIME
			_hurtbox.grant_invulnerability(JUDGE_TIME)
			_face_player()
			SoundEffect.play_from(self, wake_sound)
			_shake(8.0)
		State.YIELDED:
			duration = YIELD_TIME
			SoundEffect.play_from(self, yield_sound)
	_state_duration = maxf(duration, 0.01)
	_state_timer = _state_duration


## Paces to keep his favourite distance.
func _process_rest() -> void:
	_face_player()
	var distance: float = absf(_player.global_position.x - global_position.x)
	velocity.x = _facing * walk_speed if distance > spacing else 0.0


func _start_chain() -> void:
	_chain = _pick_chain()
	_last_opener = _chain[0]
	_next_move()


func _pick_chain() -> Array[Move]:
	var offset: Vector2 = _player.global_position - global_position
	var options: Array[Array] = [[Move.AMBUSH], [Move.PLUNGE]]
	if is_second_phase:
		options = [[Move.AMBUSH, Move.BACK_SWEEP], [Move.PLUNGE], [Move.AMBUSH, Move.PLUNGE]]
	# On a ledge, only a plunge reaches the player.
	if offset.y < -150.0:
		return [Move.PLUNGE]
	if absf(offset.x) < sweep_range:
		var sweeps: Array = [Move.SWEEP, Move.BACK_SWEEP, Move.THRUST] if is_second_phase else [Move.SWEEP, Move.BACK_SWEEP]
		options.append_array([sweeps, sweeps])
	elif absf(offset.x) < thrust_range:
		options.append_array([[Move.THRUST], [Move.THRUST]])
	options = options.filter(func(option: Array) -> bool: return option[0] != _last_opener)
	var chain: Array[Move] = []
	chain.assign(options.pick_random())
	return chain


## Carries on with the chain, or pauses once it is over.
func _next_move() -> void:
	if _chain.is_empty() or _player.is_dead():
		_enter_state(State.RECOVER)
		return
	var is_follow_up: bool = _state in [State.SWEEP, State.THRUST]
	_move = _chain.pop_front()
	match _move:
		Move.SWEEP, Move.BACK_SWEEP:
			_face_player()
			_enter_state(State.SWEEP_WINDUP, _scaled(chain_windup if is_follow_up else sweep.windup))
		Move.THRUST:
			_face_player()
			_enter_state(State.THRUST_WINDUP, _scaled(chain_windup if is_follow_up else thrust.windup))
		Move.AMBUSH, Move.PLUNGE:
			_enter_state(State.VANISHED)
	if is_second_phase and _chain.is_empty() and _move == Move.THRUST:
		_shadow_timer = shadow_delay


func _reappear() -> void:
	if _move == Move.PLUNGE:
		global_position = _get_spot_above()
		_face_player()
		_enter_state(State.HANG)
		if is_second_phase and _chain.is_empty():
			_shadow_timer = shadow_delay
	else:
		global_position = Vector2(_get_spot_beside(-_player.get_facing(), ambush_distance), _floor_y)
		_face_player()
		_enter_state(State.SWEEP_WINDUP, _scaled(ambush_windup))
	_visual.show()
	SoundEffect.play_from(self, appear_sound)
	_leave_smoke()


func _land() -> void:
	velocity = Vector2.ZERO
	SoundEffect.play_from(self, land_sound)
	_shake(plunge.screen_shake)
	_enter_state(State.RECOVER)


## Next to the player, on the given side unless a wall is in the way.
func _get_spot_beside(side: float, distance: float) -> float:
	var room_needed: float = distance + _get_body_size().x / 2.0 + CLEARANCE
	if _get_clear_distance(Vector2(side, 0.0), room_needed) < room_needed:
		side = -side
	return _player.global_position.x + side * distance


## Over the player's head, below any ceiling and clear of the walls.
func _get_spot_above() -> Vector2:
	var body: Vector2 = _get_body_size()
	var from_center: float = _player.global_position.y - _player.get_center().y
	var rise: float = _get_clear_distance(Vector2.UP, plunge_height + body.y) + from_center - body.y - CLEARANCE
	var x: float = _player.global_position.x
	var margin: float = body.x / 2.0 + CLEARANCE
	for side: float in [-1.0, 1.0]:
		x -= side * (margin - _get_clear_distance(Vector2(side, 0.0), margin))
	return Vector2(x, _player.global_position.y - minf(rise, plunge_height))


## From the player to the nearest wall, up to the given limit.
func _get_clear_distance(direction: Vector2, limit: float) -> float:
	var from: Vector2 = _player.get_center()
	var query := PhysicsRayQueryParameters2D.create(from, from + direction * limit, WORLD_MASK)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	return limit if hit.is_empty() else from.distance_to(hit.position)


## Whether his shadow is attacking or about to.
func _is_shadow_out() -> bool:
	return _shadow_timer > 0.0 or is_instance_valid(_shadow)


func _update_shadow(delta: float) -> void:
	if _shadow_timer <= 0.0:
		return
	_shadow_timer -= delta
	if _shadow_timer <= 0.0:
		_send_shadow()


## Repeats his attack: thrusts from the player's other side, plunges from above.
func _send_shadow() -> void:
	_shadow = shadow_scene.instantiate() as AnubisShadow
	_shadow.floor_y = _floor_y
	if _move == Move.PLUNGE:
		_shadow.move = AnubisShadow.Move.PLUNGE
		_shadow.attack = plunge
		_shadow.global_position = _get_spot_above()
		_shadow.facing = _facing
		_shadow.windup = _scaled(hang_time)
	else:
		var x: float = _get_spot_beside(_facing, shadow_distance)
		_shadow.move = AnubisShadow.Move.THRUST
		_shadow.attack = thrust
		_shadow.global_position = Vector2(x, _floor_y)
		_shadow.facing = signf(_player.global_position.x - x)
		_shadow.windup = _scaled(thrust.windup)
	SoundEffect.play_from(self, appear_sound)
	add_sibling(_shadow)


func _strike() -> void:
	var hit: AttackData = null
	if _state in [State.SWEEP, State.THRUST, State.PLUNGE]:
		if _hitbox.strike():
			hit = _get_attack()
	elif _state in [State.REST, State.SWEEP_WINDUP, State.THRUST_WINDUP] and _contact_hitbox.strike():
		hit = contact
	if hit != null:
		_hit_stop_timer = hit.hit_stop


func _get_attack() -> AttackData:
	match _move:
		Move.THRUST:
			return thrust
		Move.PLUNGE:
			return plunge
	return sweep


func _on_hit_received(hit: AttackData, _direction: float) -> void:
	_hit_stop_timer = hit.hit_stop
	_flash_timer = FLASH_TIME
	if health.is_depleted():
		_yield_to_player()
	elif _state == State.WAITING:
		_enter_state(State.WAKING)
	elif not is_second_phase and health.current * 2 <= health.max_health:
		is_second_phase = true
		_chain.clear()
		_enter_state(State.JUDGING)


func _yield_to_player() -> void:
	_chain.clear()
	_shadow_timer = 0.0
	if is_instance_valid(_shadow):
		_shadow.fade()
	_enter_state(State.YIELDED)
	_face_player()
	_words.show()
	_boss_bar.hide()
	died.emit()


func _leave_smoke() -> void:
	var smoke := smoke_scene.instantiate() as Node2D
	smoke.position = position + _body_shape.position
	add_sibling(smoke)


func _get_body_size() -> Vector2:
	return (_body_shape.shape as RectangleShape2D).size


func _scaled(duration: float) -> float:
	return duration / second_phase_speed if is_second_phase else duration


func _face_player() -> void:
	var offset: float = _player.global_position.x - global_position.x
	if absf(offset) > 1.0:
		_set_facing(signf(offset))


func _set_facing(direction: float) -> void:
	_facing = direction
	_visual.face(direction)


func _shake(strength: float) -> void:
	var camera := get_viewport().get_camera_2d() as FollowCamera
	if camera != null:
		camera.shake(strength)


func _update_visual(delta: float) -> void:
	(_visual.material as ShaderMaterial).set_shader_parameter("is_flashing", _flash_timer > 0.0)
	var progress: float = 1.0 - _state_timer / _state_duration
	match _state:
		State.WAITING:
			_visual.show_frame(&"idle", 0)
		State.REST:
			if is_zero_approx(velocity.x):
				_idle_time += delta
				_visual.show_frame(&"idle", int(_idle_time / IDLE_FRAME_TIME))
			else:
				_walk_distance += absf(velocity.x) * delta
				_visual.show_frame(&"walk", int(_walk_distance / WALK_FRAME_DISTANCE))
		State.SWEEP_WINDUP:
			_visual.show_progress(&"back_windup" if _move == Move.BACK_SWEEP else &"sweep_windup", progress)
		State.SWEEP:
			_visual.show_progress(&"back_sweep" if _move == Move.BACK_SWEEP else &"sweep", progress)
		State.THRUST_WINDUP:
			_visual.show_progress(&"thrust_windup", progress)
		State.THRUST:
			_visual.show_progress(&"thrust", progress)
		State.HANG:
			_visual.show_progress(&"hang", progress)
		State.PLUNGE:
			_visual.show_frame(&"plunge", int(progress * 40.0))
		State.RECOVER:
			_visual.show_progress(&"stuck" if _move == Move.PLUNGE else &"recover", progress)
		State.WAKING, State.JUDGING:
			_visual.show_progress(&"judge", progress * 1.5)
		State.YIELDED:
			_visual.show_progress(&"yield", progress * 4.0)
			modulate.a = clampf((1.0 - progress) / (1.0 - YIELD_FADE), 0.0, 1.0)
	# The slash is drawn in front of whoever it hits.
	_visual.z_index = 1 if _state in [State.SWEEP, State.THRUST, State.PLUNGE] else 0
