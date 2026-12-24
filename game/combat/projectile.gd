class_name Projectile
extends Node2D
## An attack that travels on its own until it meets a wall or has gone far enough.
## It passes through its targets unless bursts_on_hit is on.

const FRAME_TIME: float = 0.06
const FRAMES: int = 4

@export var attack: AttackData
@export var speed: float = 650.0
@export var max_distance: float = 1500.0
## Fades out over this much of its last distance.
@export var fade_distance: float = 200.0
## Ends at the first target it hits, and splashes against walls.
@export var bursts_on_hit: bool = false
@export var burst_color: Color = Color.WHITE

## 1.0 runs right, -1.0 left. Set before adding it to the tree.
var direction: float = 1.0
## Where it flies, for attacks that are aimed. Level when left at zero.
var heading: Vector2 = Vector2.ZERO
## The player's bonuses, for something the player sent. Set it before adding too.
var bonuses: DamageBonuses
var _travelled: float = 0.0
var _time: float = 0.0

@onready var _hitbox: Hitbox = $Hitbox
@onready var _visual: Sprite2D = $Visual
@onready var _wall_check: RayCast2D = $WallCheck


func _ready() -> void:
	if heading == Vector2.ZERO:
		heading = Vector2(direction, 0.0)
	_hitbox.bonuses = bonuses
	_hitbox.begin_swing(attack, direction)
	_visual.flip_h = direction < 0.0
	_wall_check.target_position = heading * _wall_check.target_position.length()


func _physics_process(delta: float) -> void:
	var distance: float = speed * delta
	position += heading * distance
	_travelled += distance
	_wall_check.force_raycast_update()
	if _wall_check.is_colliding():
		if bursts_on_hit:
			HitEffect.spawn(self, _wall_check.get_collision_point(), -direction, attack.stagger_power, burst_color)
		queue_free()
		return
	if _travelled >= max_distance or (_hitbox.strike() and bursts_on_hit):
		queue_free()
		return
	_time += delta
	_visual.frame = int(_time / FRAME_TIME) % FRAMES
	modulate.a = clampf((max_distance - _travelled) / fade_distance, 0.0, 1.0)
