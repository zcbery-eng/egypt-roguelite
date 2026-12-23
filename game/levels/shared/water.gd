@tool
class_name Water
extends Node2D
## A pool of water. Its position is the left end of the surface.
##
## Whoever is in deeper than their middle moves slower, falls slower and jumps
## higher. They ask for the water they are in with at(); wading changes nothing.

const GROUP: StringName = &"water"
const PIXEL: float = 3.0
const SURFACE_FRAMES: int = 8
const SURFACE_FPS: float = 7.0
## Height of one surface frame in art pixels. Half of it is above the water line.
const SURFACE_HEIGHT: int = 8

## Width and depth in screen pixels.
@export var size: Vector2 = Vector2(960, 360):
	set(value):
		size = value
		_resize()

@export_group("Movement")
## Multiplies running speed.
@export_range(0.1, 1.0, 0.05) var speed_scale: float = 0.7
## These replace the player's own jump settings.
@export var jump_height: float = 380.0
@export var time_to_peak: float = 0.66
@export var time_to_fall: float = 0.72
@export var max_fall_speed: float = 600.0
## How quickly a faster fall is slowed down.
@export var drag: float = 7000.0

@export var splash_sound: AudioStream

var _time: float = 0.0

@onready var _body: Sprite2D = $Body
@onready var _surface: Sprite2D = $Surface
@onready var _splash: CPUParticles2D = $Splash


# Before anything is ready, so enemies can find their water when they are.
func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_resize()


func _process(delta: float) -> void:
	_time += delta
	_surface.region_rect.position.y = int(_time * SURFACE_FPS) % SURFACE_FRAMES * SURFACE_HEIGHT


## The water at a point in the same scene tree, or null when it is dry.
static func at(node: Node2D, point: Vector2) -> Water:
	for water: Water in node.get_tree().get_nodes_in_group(GROUP):
		if Rect2(water.global_position, water.size).has_point(point):
			return water
	return null


## Throws up drops where something breaks the surface.
func splash(global_x: float) -> void:
	_splash.global_position = Vector2(global_x, global_position.y)
	_splash.restart()
	SoundEffect.play_from(_splash, splash_sound)


func _resize() -> void:
	if not is_node_ready():
		return
	_body.region_rect.size = size / PIXEL
	_surface.region_rect.size = Vector2(size.x / PIXEL, SURFACE_HEIGHT)
