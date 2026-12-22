class_name TombGuardian
extends CharacterBody2D
## The boss at the end of the tomb. A sarcophagus that hops, slams and swings
## its lid; below half health it breaks open and the faster mummy-king inside
## fights on, adding a charge.
##
## Every attack glows red first and leaves an opening after. Hits never stagger
## it: the rests between attacks are the time to strike.

signal woke
signal died

enum State {
	ASLEEP, WAKING, REST, CROUCH, AIRBORNE, LANDED, SWIPE_WINDUP, SWIPE, SWIPE_RECOVER,
	SUMMON, BREAKING, CHARGE_WINDUP, CHARGE, DAZED, DEAD,
}
enum Phase { SEALED, FREED }

const GRAVITY: float = 3000.0
const FLASH_TIME: float = 0.1
const WAKE_TIME: float = 1.2
const BREAK_TIME: float = 1.4
const DEATH_TIME: float = 1.6
## Not yet landed for this long after leaving the floor, so a hop always flies.
const TAKEOFF_TIME: float = 0.05
## Second slam of a double slam, after the first lands.
const FOLLOW_UP_WINDUP: float = 0.3
## Share of the summon time after which the swarm appears.
const SUMMON_MOMENT: float = 0.6
const KILL_DAMAGE: int = 9999
## Animation rows of each sheet: row and frame count. Both sheets face right.
const ANIMATIONS: Dictionary = {
	Phase.SEALED: {
		&"idle": Vector2i(0, 4), &"crouch": Vector2i(1, 3), &"air": Vector2i(2, 2),
		&"land": Vector2i(3, 2), &"swipe_windup": Vector2i(4, 3), &"swipe": Vector2i(5, 2),
		&"swipe_recover": Vector2i(6, 4), &"summon": Vector2i(7, 3), &"break": Vector2i(8, 4),
		&"empty": Vector2i(9, 1),
	},
	Phase.FREED: {
		&"idle": Vector2i(0, 4), &"walk": Vector2i(1, 6), &"crouch": Vector2i(2, 3),
		&"air": Vector2i(3, 2), &"land": Vector2i(4, 2), &"swipe_windup": Vector2i(5, 3),
		&"swipe": Vector2i(6, 2), &"swipe_recover": Vector2i(7, 3), &"summon": Vector2i(8, 3),
		&"charge_windup": Vector2i(9, 2), &"charge": Vector2i(10, 2), &"dazed": Vector2i(11, 2),
		&"death": Vector2i(12, 5),
	},
}
const IDLE_FRAME_TIME: float = 0.2
const WALK_FRAME_DISTANCE: float = 22.0

@export var display_name: String = "The Sealed King"
## The player waking it, measured sideways.
@export var wake_distance: float = 1000.0
## The landing of a hop. Its windup is the crouch, its recovery the pause after.
@export var slam: AttackData
## The lid's swing, later the mummy-king's arm.
@export var swipe: AttackData
@export var charge_attack: AttackData
## Touching its body.
@export var contact: AttackData
@export var shockwave_scene: PackedScene
@export var summon_scene: PackedScene
## What the player earns for defeating it. Its swarms give nothing.
@export var ankhs: int = 50
@export var freed_sheet: Texture2D
@export var wake_sound: AudioStream
@export var slam_sound: AudioStream
@export var break_sound: AudioStream
@export var death_sound: AudioStream

@export_group("Behaviour")
## Pause between attacks while sealed.
@export var rest_time: float = 1.1
## Freed, every time divides by this.
@export var freed_speed: float = 1.4
@export var air_time: float = 0.65
## Closer than this, it swings instead of hopping.
@export var swipe_range: float = 260.0
## Farther than this, it may release a swarm.
@export var summon_range: float = 450.0
@export var summon_time: float = 0.8
@export var max_swarms: int = 2
@export var walk_speed: float = 170.0
@export var charge_speed: float = 950.0
## Longest charge. It normally ends at a wall first.
@export var charge_time: float = 2.0
@export var dazed_time: float = 1.0
@export var sealed_body: Vector2 = Vector2(120, 300)
@export var freed_body: Vector2 = Vector2(84, 216)

var phase: Phase = Phase.SEALED
var _state: State = State.ASLEEP
var _state_timer: float = 0.0
var _state_duration: float = 1.0
var _active_timer: float = 0.0
var _hit_stop_timer: float = 0.0
var _flash_timer: float = 0.0
var _facing: float = -1.0
var _slams_left: int = 0
var _last_attack: State = State.REST
var _summoned: Array[Node2D] = []
var _idle_time: float = 0.0
var _walk_distance: float = 0.0
var _player: Player

@onready var health: Health = $Health
@onready var _body_shape: CollisionShape2D = $CollisionShape2D
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _hitbox: Hitbox = $Hitbox
@onready var _contact_hitbox: Hitbox = $ContactHitbox
@onready var _visual: Sprite2D = $Visual
@onready var _boss_bar: BossBar = $BossBar


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as Player
	_hurtbox.hit_received.connect(_on_hit_received)
	_boss_bar.title = display_name
	_set_body(sealed_body)
	_set_facing(_facing)
	_update_visual(0.0)


func _physics_process(delta: float) -> void:
	if _hit_stop_timer > delta * 0.5:
		_hit_stop_timer -= delta
		return
	_flash_timer = maxf(_flash_timer - delta, 0.0)
	_state_timer -= delta
	_active_timer -= delta
	velocity.y += GRAVITY * delta
	_process_state(delta)
	_strike()
	move_and_slide()
	_update_visual(delta)


func is_awake() -> bool:
	return _state not in [State.ASLEEP, State.DEAD]


func get_state() -> State:
	return _state


func _process_state(delta: float) -> void:
	# Half a tick of tolerance rounds to the nearest whole tick.
	var is_done: bool = _state_timer < delta * 0.5
	match _state:
		State.ASLEEP:
			if _player != null and not _player.is_dead() and absf(_player.global_position.x - global_position.x) < wake_distance:
				_enter_state(State.WAKING)
		State.REST:
			_process_rest()
			if is_done:
				_choose_attack()
		State.AIRBORNE:
			if is_on_floor() and _state_duration - _state_timer > TAKEOFF_TIME:
				_land()
		State.CHARGE:
			velocity.x = _facing * charge_speed
			if is_on_wall():
				_hit_wall()
			elif is_done:
				_enter_state(State.DAZED, dazed_time)
		State.SUMMON:
			velocity.x = 0.0
			if _state_timer <= _state_duration * (1.0 - SUMMON_MOMENT) and _state_timer + delta > _state_duration * (1.0 - SUMMON_MOMENT):
				_release_swarm()
			if is_done:
				_enter_state(State.REST)
		_:
			if is_on_floor():
				velocity.x = 0.0
			if is_done:
				_finish_timed_state()


func _finish_timed_state() -> void:
	match _state:
		State.WAKING, State.SWIPE_RECOVER, State.DAZED:
			_enter_state(State.REST)
		State.CROUCH:
			_hop()
		State.LANDED:
			if _slams_left > 0:
				_enter_state(State.CROUCH, FOLLOW_UP_WINDUP)
			else:
				_enter_state(State.REST)
		State.SWIPE_WINDUP:
			_enter_state(State.SWIPE, swipe.active)
		State.SWIPE:
			_enter_state(State.SWIPE_RECOVER, _scaled(swipe.recovery))
		State.CHARGE_WINDUP:
			_enter_state(State.CHARGE, charge_time)
		State.BREAKING:
			_free_the_king()
		State.DEAD:
			queue_free()


## Duration is the state's length; zero uses its usual one.
func _enter_state(state: State, duration: float = 0.0) -> void:
	_state = state
	match state:
		State.WAKING:
			duration = WAKE_TIME
			_face_player()
			SoundEffect.play_from(self, wake_sound)
			_shake(6.0)
			_boss_bar.show()
			woke.emit()
		State.REST:
			duration = _scaled(rest_time)
		State.CROUCH:
			if duration == 0.0:
				duration = _scaled(slam.windup)
			_face_player()
		State.AIRBORNE:
			duration = 5.0
		State.LANDED:
			duration = _scaled(slam.recovery)
		State.SWIPE_WINDUP:
			duration = _scaled(swipe.windup)
			_face_player()
		State.SWIPE:
			_hitbox.begin_swing(swipe, _facing)
			_active_timer = swipe.active
		State.SUMMON:
			duration = _scaled(summon_time)
			_face_player()
		State.CHARGE_WINDUP:
			duration = charge_attack.windup
			_face_player()
		State.CHARGE:
			_hitbox.begin_swing(charge_attack, _facing)
			_active_timer = duration
		State.BREAKING:
			duration = BREAK_TIME
			velocity.x = 0.0
			_hurtbox.grant_invulnerability(BREAK_TIME)
			SoundEffect.play_from(self, break_sound)
			_shake(14.0)
		State.DEAD:
			duration = DEATH_TIME
			velocity.x = 0.0
			SoundEffect.play_from(self, death_sound)
			_shake(14.0)
	_state_duration = maxf(duration, 0.01)
	_state_timer = _state_duration


func _process_rest() -> void:
	_face_player()
	var distance: float = absf(_player.global_position.x - global_position.x)
	var walks: bool = phase == Phase.FREED and distance > swipe_range * 0.6 and is_on_floor()
	velocity.x = _facing * walk_speed if walks else 0.0


func _choose_attack() -> void:
	if _player == null or _player.is_dead():
		_enter_state(State.REST)
		return
	var distance: float = absf(_player.global_position.x - global_position.x)
	var choice: State = State.CROUCH
	if distance < swipe_range and _last_attack != State.SWIPE_WINDUP:
		choice = State.SWIPE_WINDUP
	else:
		var options: Array[State] = [State.CROUCH, State.CROUCH]
		_summoned = _summoned.filter(func(swarm: Node2D) -> bool: return is_instance_valid(swarm))
		if distance > summon_range and _summoned.size() < max_swarms and _last_attack != State.SUMMON:
			options.append(State.SUMMON)
		if phase == Phase.FREED and _last_attack != State.CHARGE_WINDUP:
			options.append_array([State.CHARGE_WINDUP, State.CHARGE_WINDUP])
		choice = options.pick_random()
	_last_attack = choice
	_slams_left = 2 if phase == Phase.FREED else 1
	_enter_state(choice)


## Jumps to land where the player stands, within the room.
func _hop() -> void:
	var flight: float = _scaled(air_time)
	var target: float = _player.global_position.x
	velocity = Vector2((target - global_position.x) / flight, -GRAVITY * flight / 2.0)
	_enter_state(State.AIRBORNE)


func _land() -> void:
	velocity.x = 0.0
	_slams_left -= 1
	_hitbox.begin_swing(slam, _facing)
	_active_timer = slam.active
	SoundEffect.play_from(self, slam_sound)
	_shake(slam.screen_shake)
	for direction: float in [-1.0, 1.0]:
		_send_shockwave(direction, _body_shape.shape.get_rect().size.x / 2.0)
	_enter_state(State.LANDED)


func _hit_wall() -> void:
	SoundEffect.play_from(self, slam_sound)
	_shake(slam.screen_shake)
	_send_shockwave(-_facing, _body_shape.shape.get_rect().size.x / 2.0)
	_enter_state(State.DAZED, dazed_time)


func _send_shockwave(direction: float, gap: float) -> void:
	var wave := shockwave_scene.instantiate() as Projectile
	wave.direction = direction
	wave.position = position + Vector2(direction * gap, 0.0)
	get_parent().add_child.call_deferred(wave)


func _release_swarm() -> void:
	var swarm := summon_scene.instantiate() as Node2D
	swarm.position = position + Vector2(_facing * 150.0, 0.0)
	get_parent().add_child.call_deferred(swarm)
	_summoned.append(swarm)


func _strike() -> void:
	var is_attacking: bool = _active_timer > 0.0 and _state in [State.LANDED, State.SWIPE, State.CHARGE]
	var hit: AttackData = null
	if is_attacking and _hitbox.strike():
		hit = _hitbox_attack()
	# While charging only its front hurts, so a dodge through it can clear its back.
	elif _state not in [State.ASLEEP, State.WAKING, State.BREAKING, State.CHARGE, State.DEAD] and _contact_hitbox.strike():
		hit = contact
	if hit != null:
		_hit_stop_timer = hit.hit_stop


func _hitbox_attack() -> AttackData:
	match _state:
		State.SWIPE:
			return swipe
		State.CHARGE:
			return charge_attack
	return slam


func _on_hit_received(hit: AttackData, _direction: float) -> void:
	_hit_stop_timer = hit.hit_stop
	_flash_timer = FLASH_TIME
	if health.is_depleted():
		_die()
	elif _state == State.ASLEEP:
		_enter_state(State.WAKING)
	elif phase == Phase.SEALED and _state != State.BREAKING and health.current * 2 <= health.max_health:
		_enter_state(State.BREAKING)


func _die() -> void:
	_enter_state(State.DEAD)
	var crumble := AttackData.new()
	crumble.damage = KILL_DAMAGE
	crumble.knockback = Vector2.ZERO
	for swarm: Node2D in _summoned:
		if is_instance_valid(swarm):
			(swarm.get_node("Hurtbox") as Hurtbox).receive_hit(crumble, _facing)
	_boss_bar.hide()
	died.emit()


## The lid is gone: the empty coffin stays behind and the mummy-king fights on.
func _free_the_king() -> void:
	var coffin := Sprite2D.new()
	coffin.texture = _visual.texture
	coffin.hframes = _visual.hframes
	coffin.vframes = _visual.vframes
	coffin.frame_coords = Vector2i(0, ANIMATIONS[Phase.SEALED][&"empty"].x)
	coffin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coffin.scale = _visual.scale
	coffin.flip_h = _visual.flip_h
	coffin.position = position + _visual.position
	coffin.z_index = -1
	get_parent().add_child(coffin)
	phase = Phase.FREED
	_visual.texture = freed_sheet
	_visual.hframes = 6
	_visual.vframes = 13
	_set_body(freed_body)
	_enter_state(State.REST)


## Sets the solid body, where it can be hit and where touching hurts.
func _set_body(size: Vector2) -> void:
	var body := RectangleShape2D.new()
	body.size = size
	_body_shape.shape = body
	_body_shape.position = Vector2(0.0, -size.y / 2.0)
	var hurt_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
	hurt_shape.shape = body
	hurt_shape.position = _body_shape.position
	var touch := contact.duplicate() as AttackData
	touch.hitbox_size = size
	touch.hitbox_offset = _body_shape.position
	touch.swing_sound = null
	contact = touch
	_contact_hitbox.begin_swing(contact, 1.0)


func _scaled(duration: float) -> float:
	return duration / freed_speed if phase == Phase.FREED else duration


func _face_player() -> void:
	if _player == null:
		return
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
	var progress: float = 1.0 - _state_timer / _state_duration
	match _state:
		State.ASLEEP:
			_show(&"idle", 0)
		State.REST:
			if not is_zero_approx(velocity.x) and phase == Phase.FREED:
				_walk_distance += absf(velocity.x) * delta
				_show(&"walk", int(_walk_distance / WALK_FRAME_DISTANCE))
			else:
				_idle_time += delta
				_show(&"idle", 1 + int(_idle_time / IDLE_FRAME_TIME) % 3)
		State.WAKING:
			_show(&"idle", 1 + int(progress * 3.0))
		State.AIRBORNE:
			_show(&"air", 0 if velocity.y < 0.0 else 1)
		State.SWIPE:
			_show_progress(&"swipe", 1.0 - _active_timer / swipe.active)
		State.DEAD:
			_show_progress(&"death" if phase == Phase.FREED else &"break", progress * 1.3)
		State.LANDED:
			_show_progress(&"land", progress)
		State.CHARGE:
			_walk_distance += absf(velocity.x) * delta
			_show(&"charge", int(_walk_distance / WALK_FRAME_DISTANCE))
		_:
			var names: Dictionary = {
				State.CROUCH: &"crouch", State.SWIPE_WINDUP: &"swipe_windup",
				State.SWIPE_RECOVER: &"swipe_recover", State.SUMMON: &"summon",
				State.BREAKING: &"break", State.CHARGE_WINDUP: &"charge_windup", State.DAZED: &"dazed",
			}
			_show_progress(names[_state], progress)


func _show_progress(animation: StringName, progress: float) -> void:
	var count: int = ANIMATIONS[phase][animation].y
	_show(animation, clampi(int(progress * count), 0, count - 1))


func _show(animation: StringName, index: int) -> void:
	var row: Vector2i = ANIMATIONS[phase][animation]
	_visual.frame_coords = Vector2i(index % row.y, row.x)
	# Keep the slash in front of whoever it hits.
	_visual.z_index = 1 if animation in [&"swipe", &"charge"] else 0
