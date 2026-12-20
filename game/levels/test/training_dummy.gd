class_name TrainingDummy
extends CharacterBody2D
## Takes hits and knockback, then resets shortly after the last hit.

const GRAVITY: float = 3000.0
const FRICTION: float = 2400.0
const FLASH_TIME: float = 0.1

@export var reset_delay: float = 2.0

var _hit_stop_timer: float = 0.0
var _flash_timer: float = 0.0
var _reset_timer: float = 0.0

@onready var _home: Vector2 = global_position
@onready var _health: Health = $Health
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _visual: Polygon2D = $PlaceholderVisual
@onready var _label: Label = $HealthLabel


func _ready() -> void:
	_hurtbox.hit_received.connect(_on_hit_received)
	_health.changed.connect(_on_health_changed)
	_on_health_changed(_health.current, _health.max_health)


func _physics_process(delta: float) -> void:
	if _hit_stop_timer > delta * 0.5:
		_hit_stop_timer -= delta
		return

	_flash_timer = maxf(_flash_timer - delta, 0.0)
	_update_color()
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)
	else:
		velocity.y += GRAVITY * delta
	move_and_slide()

	if _reset_timer > 0.0:
		_reset_timer -= delta
		if _reset_timer <= 0.0:
			_reset()


func _on_hit_received(attack: AttackData, direction: float) -> void:
	_hit_stop_timer = attack.hit_stop
	_flash_timer = FLASH_TIME
	_reset_timer = reset_delay
	velocity = Vector2(attack.knockback.x * direction, attack.knockback.y)
	_update_color()


func _on_health_changed(current: int, maximum: int) -> void:
	_label.text = "%d / %d" % [current, maximum]


func _reset() -> void:
	global_position = _home
	velocity = Vector2.ZERO
	reset_physics_interpolation()
	_health.restore()
	_update_color()


func _update_color() -> void:
	if _flash_timer > 0.0:
		_visual.color = Color.WHITE
	elif _health.is_depleted():
		_visual.color = Color(0.25, 0.22, 0.22)
	else:
		_visual.color = Color(0.7, 0.25, 0.22)
