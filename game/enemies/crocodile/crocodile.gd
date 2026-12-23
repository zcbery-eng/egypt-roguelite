class_name Crocodile
extends Enemy
## Floats with only its eyes showing, and lunges at players in the water.
##
## Once it has noticed the player it hunts them for good: along the surface while
## they are out of the water, and around walls and over drops to reach them in it.
## It only lunges at players in the water. Place it in a pool, float_depth below
## the surface.

const SWIM_ACCELERATION: float = 1600.0
## Closer than this to where it is going counts as there.
const ARRIVE_DISTANCE: float = 8.0
## Closer sideways than this it keeps its direction, instead of turning to and fro.
const TURN_DISTANCE: float = 40.0
## A player this far above the surface, or less, counts as in the water.
const SURFACE_REACH: float = 30.0
## A lunge slowed this much by walls is over.
const BLOCKED_SPEED: float = 120.0
## A player this far behind it can still be reached by lunging up or down.
const TURN_REACH: float = 80.0
const MIN_SPLASH_SPEED: float = 250.0
## Looking for a way past something solid: steps to try, and how far past to look.
const DETOUR_STEP: float = 30.0
const DETOUR_LOOK_AHEAD: float = 40.0
## How long it keeps to the way it found, or waits before looking
## again. Must be enough to swim its own length and a thick wall.
const DETOUR_TIME: float = 1.2

## Lunge speed. With the attack's active time this sets how far it goes.
@export var lunge_speed: float = 860.0
## Steepest lunge, in degrees from level.
@export_range(0.0, 90.0, 1.0) var max_lunge_angle: float = 80.0
## How far its feet hang below the surface. Its eyes stay above it, and it clears
## the floor where players wade.
@export var float_depth: float = 45.0
@export var float_speed: float = 170.0
## Share of its speed that is left on dry land.
@export_range(0.0, 1.0, 0.05) var crawl_ratio: float = 0.5

## The water it is in now, or null.
var _water: Water
var _detour_timer: float = 0.0
var _has_detour: bool = false
## Where the way past begins, and the direction that is open from there.
var _detour_start: Vector2
var _detour_direction: Vector2


func _ready() -> void:
	super()
	_water = Water.at(self, _hurtbox.get_center())


func _physics_process(delta: float) -> void:
	super(delta)
	# Swimming never lifts it out of the water.
	if _water != null and velocity.y <= 0.0:
		global_position.y = maxf(global_position.y, _get_rest_height())


## In water each state sets its own height. Out of it, it falls like any enemy.
func _apply_gravity(delta: float) -> void:
	var previous: Water = _water
	_water = Water.at(self, _hurtbox.get_center())
	if _water == null:
		super(delta)
	elif previous == null and velocity.y >= MIN_SPLASH_SPEED:
		_water.splash(global_position.x)


## Harmless until it has shown itself, since it is easy to miss.
func _hurts_to_touch() -> bool:
	return _state != State.PATROL and super()


## Lies in wait.
func _process_patrol() -> void:
	if _can_reach_player() and _is_player_within(notice_range) and _has_clear_view():
		_enter_state(State.ALERT)
		return
	velocity.x = 0.0
	_float()


func _process_chase() -> void:
	if _player == null or _player.is_dead():
		_enter_state(State.PATROL)
		return
	var can_reach: bool = _can_reach_player()
	var offset: Vector2 = _get_offset_to_player()
	if absf(offset.x) > TURN_DISTANCE:
		_set_facing(signf(offset.x))
	if can_reach and _is_player_within(attack_range) and _has_clear_view():
		_face_player()
		_enter_state(State.WINDUP)
		return
	if _water == null:
		velocity.x = _facing * chase_speed * crawl_ratio if absf(offset.x) > TURN_DISTANCE else 0.0
		return
	if can_reach:
		_swim(offset)
		return
	# Out of reach, it follows at the surface.
	var height: float = _get_rest_height() - global_position.y
	_swim(Vector2(offset.x if absf(offset.x) > TURN_DISTANCE else 0.0, height))
	if not _has_detour:
		_float()


func _swim(offset: Vector2) -> void:
	var delta: float = get_physics_process_delta_time()
	_detour_timer -= delta
	if _detour_timer <= 0.0:
		_has_detour = false
		var blocked: Vector2 = _get_blocked_direction(offset)
		if blocked != Vector2.ZERO:
			_look_for_detour(blocked)
	if _has_detour:
		var way: Vector2 = _detour_start - global_position
		# Only sideways to the blocked direction, then only along it.
		way -= way.project(_detour_direction)
		var is_there: bool = way.length() <= ARRIVE_DISTANCE
		# Keeps correcting on the way through, since openings can be tight.
		offset = way * 4.0 + _detour_direction * DETOUR_LOOK_AHEAD if is_there else way
	if offset.length() <= ARRIVE_DISTANCE:
		velocity = Vector2.ZERO
	else:
		velocity = velocity.move_toward(offset.normalized() * chase_speed, SWIM_ACCELERATION * delta)


## The way it wants to go but cannot: sideways into a wall, or straight up or
## down into a ledge. Zero when nothing is in its way.
func _get_blocked_direction(offset: Vector2) -> Vector2:
	if offset.x != 0.0 and is_on_wall() and get_wall_normal().x * offset.x < 0.0:
		return Vector2(signf(offset.x), 0.0)
	if absf(offset.y) > maxf(absf(offset.x), ARRIVE_DISTANCE):
		if (is_on_ceiling() and offset.y < 0.0) or (is_on_floor() and offset.y > 0.0):
			return Vector2(0.0, signf(offset.y))
	return Vector2.ZERO


## Finds the nearest spot to either side, in this water, from which the blocked
## direction is open.
func _look_for_detour(direction: Vector2) -> void:
	_detour_timer = DETOUR_TIME
	var area := Rect2(_water.global_position, _water.size + Vector2.ONE)
	var side := Vector2(absf(direction.y), absf(direction.x))
	for i: int in range(1, ceili(area.size.dot(side) / DETOUR_STEP) + 1):
		for step: Vector2 in [side * i * DETOUR_STEP, side * -i * DETOUR_STEP]:
			var start: Vector2 = global_position + step
			# The surface itself is often the only way over a ledge.
			start.y = maxf(start.y, _get_rest_height())
			step = start - global_position
			if not area.has_point(start) or test_move(global_transform, step):
				continue
			if not test_move(global_transform.translated(step), direction * DETOUR_LOOK_AHEAD):
				_has_detour = true
				_detour_start = start
				_detour_direction = direction
				# Long enough to get there, then past whatever is in the way.
				_detour_timer += step.length() / chase_speed
				return


func _move_in_timed_state(delta: float) -> void:
	match _state:
		State.STRIKE:
			# Slides along a wall it only brushes on the way up or down.
			if is_on_wall() and get_real_velocity().length() < BLOCKED_SPEED:
				_state_timer = 0.0
		State.ALERT, State.WINDUP:
			velocity.x = 0.0
			if _water != null:
				velocity.y = 0.0
		_:
			velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
			if _water == null:
				return
			velocity.y = move_toward(velocity.y, 0.0, FRICTION * delta)
			if is_zero_approx(velocity.x):
				_float()


func _enter_state(state: State) -> void:
	super(state)
	if state == State.STRIKE:
		velocity = _get_lunge_direction() * lunge_speed
		if _water != null and global_position.y - _get_rest_height() < ARRIVE_DISTANCE:
			_water.splash(_hurtbox.get_center().x)


## Straight at the player, but never turning around after its warning.
func _get_lunge_direction() -> Vector2:
	var offset: Vector2 = _get_offset_to_player()
	var ahead: float = offset.x * _facing
	if ahead < -TURN_REACH or _water == null:
		return Vector2(_facing, 0.0)
	var limit: float = deg_to_rad(max_lunge_angle)
	var angle: float = clampf(atan2(offset.y, maxf(ahead, 0.0)), -limit, limit)
	return Vector2(cos(angle) * _facing, sin(angle))


func _get_offset_to_player() -> Vector2:
	return _player.get_center() - _hurtbox.get_center()


## Whether the player is in any water, or barely above it. On dry land itself,
## it attacks whoever is near.
func _can_reach_player() -> bool:
	if _player == null or _player.is_dead():
		return false
	var feet: Vector2 = _player.global_position
	return (_water == null or Water.at(self, feet + Vector2.UP) != null
			or Water.at(self, feet + Vector2.DOWN * SURFACE_REACH) != null)


func _get_rest_height() -> float:
	return _water.global_position.y + float_depth


## Drifts to where only its eyes show.
func _float() -> void:
	if _water == null:
		return
	var distance: float = _get_rest_height() - global_position.y
	velocity.y = clampf(distance / get_physics_process_delta_time(), -float_speed, float_speed)
