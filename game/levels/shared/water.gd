@tool
class_name Water
extends Node2D
## A pool of water. Its position is the left end of the surface.
##
## Whoever is in deeper than their middle moves slower, falls slower and jumps
## higher. They ask for the water they are in with at(); wading changes nothing.
## Anything may stir the surface with splash(), wade() and ripple().

const GROUP: StringName = &"water"
## Slower crossings, such as walking down a bank, make no splash.
const MIN_SPLASH_SPEED: float = 250.0
## Speed at which a splash is at its largest.
const FULL_SPLASH_SPEED: float = 1700.0
const SPLASH_DROPS: Vector2i = Vector2i(8, 44)
## How hard the largest splash and a single step push the surface.
const SPLASH_PUSH: float = 2.6
const STEP_PUSH: float = 0.35
## Below this strength a splash uses the smaller sound.
const LARGE_SPLASH: float = 0.5
const QUIETEST_SPLASH: float = 0.2
const STEP_VOLUME: float = 0.3

## Width and depth in screen pixels.
@export var size: Vector2 = Vector2(960, 360):
	set(value):
		size = value
		if is_node_ready():
			_surface.size = size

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

@export_group("Sounds")
@export var splash_sound: AudioStream
@export var small_splash_sound: AudioStream
@export var wade_sound: AudioStream

@onready var _surface: WaterSurface = $Surface
@onready var _splash: CPUParticles2D = $Splash


# Before anything is ready, so enemies can find their water when they are.
func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_surface.size = size


## The water at a point in the same scene tree, or null when it is dry.
static func at(node: Node2D, point: Vector2) -> Water:
	for water: Water in node.get_tree().get_nodes_in_group(GROUP):
		if Rect2(water.global_position, water.size).has_point(point):
			return water
	return null


## Throws up drops and waves where something breaks the surface. The faster it
## was, the larger and louder the splash.
func splash(global_x: float, speed: float = 1400.0) -> void:
	var strength: float = clampf(inverse_lerp(MIN_SPLASH_SPEED, FULL_SPLASH_SPEED, speed), 0.1, 1.0)
	_splash.global_position = Vector2(global_x, global_position.y)
	_splash.amount = roundi(lerpf(SPLASH_DROPS.x, SPLASH_DROPS.y, strength))
	_splash.initial_velocity_min = lerpf(80.0, 180.0, strength)
	_splash.initial_velocity_max = lerpf(240.0, 760.0, strength)
	_splash.restart()
	ripple(global_x, SPLASH_PUSH * strength)
	var sound: AudioStream = splash_sound if strength >= LARGE_SPLASH else small_splash_sound
	SoundEffect.play_from(_splash, sound, lerpf(QUIETEST_SPLASH, 1.0, pow(strength, 1.5)))


## A step through shallow water: a small ripple and a faint sound.
func wade(global_x: float) -> void:
	ripple(global_x, STEP_PUSH)
	_splash.global_position = Vector2(global_x, global_position.y)
	SoundEffect.play_from(_splash, wade_sound, STEP_VOLUME)


## Sends waves out from a point, without drops or sound.
func ripple(global_x: float, strength: float) -> void:
	_surface.push(global_x - global_position.x, strength)


## Height of the surface at a point, waves included.
func get_surface_y(global_x: float) -> float:
	return global_position.y + _surface.get_offset_at(global_x - global_position.x)
