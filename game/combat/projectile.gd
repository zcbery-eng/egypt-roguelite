class_name Projectile
extends Node2D
## An attack that travels on its own, through every target, until it meets a wall
## or has gone far enough.

const FRAME_TIME: float = 0.06
const FRAMES: int = 4

@export var attack: AttackData
@export var speed: float = 650.0
@export var max_distance: float = 1500.0
## Fades out over this much of its last distance.
@export var fade_distance: float = 200.0

## 1.0 runs right, -1.0 left. Set before adding it to the tree.
var direction: float = 1.0
## The player's bonuses, for something the player sent. Set it before adding too.
var bonuses: DamageBonuses
var _travelled: float = 0.0
var _time: float = 0.0

@onready var _hitbox: Hitbox = $Hitbox
@onready var _visual: Sprite2D = $Visual
@onready var _wall_check: RayCast2D = $WallCheck


func _ready() -> void:
	_hitbox.bonuses = bonuses
	_hitbox.begin_swing(attack, direction)
	_visual.flip_h = direction < 0.0
	_wall_check.target_position.x = absf(_wall_check.target_position.x) * direction


func _physics_process(delta: float) -> void:
	var distance: float = speed * delta
	position.x += direction * distance
	_travelled += distance
	_wall_check.force_raycast_update()
	if _wall_check.is_colliding() or _travelled >= max_distance:
		queue_free()
		return
	_hitbox.strike()
	_time += delta
	_visual.frame = int(_time / FRAME_TIME) % FRAMES
	modulate.a = clampf((max_distance - _travelled) / fade_distance, 0.0, 1.0)
