class_name Tide
extends Node
## Raises and lowers a room's water, over and over, once started.
##
## Before every change the gauges' pointers slide to the coming level, and water
## pours from the spouts before and while it rises. Heights are global.

enum State { STILL, WARNING, MOVING }

const POINTER_TIME: float = 0.5
const STREAM_SPEED: float = 220.0
## Height of one screen pixel of stream in its texture.
const PIXEL: float = 3.0

@export var water: Water
## Slide along the gauges. Each is at the water's level when nothing is changing.
@export var pointers: Array[Node2D] = []
## Falling water, from a spout down to the surface.
@export var streams: Array[Sprite2D] = []
@export var low_surface: float = 930.0
@export var high_surface: float = 650.0
@export var bottom: float = 960.0

@export_group("Timing")
@export var low_time: float = 13.0
@export var high_time: float = 13.0
@export var warning_time: float = 1.8
@export var change_time: float = 2.6

@export var warning_sound: AudioStream

var is_running: bool = false
var is_high: bool = false
var _state: State = State.STILL
var _timer: float = 0.0
var _surface: float


func _ready() -> void:
	_surface = low_surface
	_show_surface()
	for pointer: Node2D in pointers:
		pointer.global_position.y = _surface
	for stream: Sprite2D in streams:
		stream.hide()


func _physics_process(delta: float) -> void:
	_timer -= delta
	match _state:
		State.STILL:
			if is_running and _timer <= 0.0:
				_warn()
		State.WARNING:
			if _timer <= 0.0:
				_state = State.MOVING
		State.MOVING:
			var target: float = _get_target()
			var speed: float = absf(high_surface - low_surface) / change_time
			_surface = move_toward(_surface, target, speed * delta)
			_show_surface()
			if _surface == target:
				_rest()
	_update_streams(delta)


## Starts from low water.
func start() -> void:
	is_running = true
	_timer = low_time


## Changes at once, still after the usual warning. Does nothing during a change.
func hurry() -> void:
	if is_running and _state == State.STILL:
		_timer = 0.0


## Lets the water out for good.
func stop() -> void:
	is_running = false
	is_high = false
	_state = State.MOVING
	_move_pointers()


func is_changing() -> bool:
	return _state != State.STILL


func _warn() -> void:
	is_high = not is_high
	_state = State.WARNING
	_timer = warning_time
	_move_pointers()
	# Heard everywhere: the water is as wide as the room.
	SoundEffect.play_from(get_viewport().get_camera_2d(), warning_sound)


func _rest() -> void:
	_state = State.STILL
	_timer = high_time if is_high else low_time


func _get_target() -> float:
	return high_surface if is_high else low_surface


func _move_pointers() -> void:
	var tween: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for pointer: Node2D in pointers:
		tween.tween_property(pointer, "global_position:y", _get_target(), POINTER_TIME)


func _show_surface() -> void:
	water.global_position.y = _surface
	water.size = Vector2(water.size.x, bottom - _surface)


func _update_streams(delta: float) -> void:
	var is_pouring: bool = is_high and _state != State.STILL
	for stream: Sprite2D in streams:
		stream.visible = is_pouring
		if is_pouring:
			stream.region_rect.position.y -= STREAM_SPEED * delta / PIXEL
			stream.region_rect.size.y = (_surface - stream.global_position.y) / PIXEL
