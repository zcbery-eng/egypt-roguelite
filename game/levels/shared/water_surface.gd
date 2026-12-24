@tool
class_name WaterSurface
extends Node2D
## Draws a pool and lets waves travel over it.
##
## The surface is a row of columns on springs. Whatever breaks it pushes a few of
## them down, and their neighbors follow. Heights are in art pixels, so the picture
## stays on the pixel grid. Still water costs nothing but its small animation.

const PIXEL: float = 3.0
## Width of one column in art pixels.
const COLUMN: int = 2
const FRAMES: int = 8
const FPS: float = 7.0
## Height of one surface frame in art pixels. Half of it is above the water line.
const FRAME_HEIGHT: int = 8

const STIFFNESS: float = 0.012
const DAMPING: float = 0.022
## Pull between neighbors. Above 0.5 the waves would grow without end.
const SPREAD: float = 0.4
const STEPS_PER_TICK: int = 2
## Slowest and lowest wave that still counts as moving.
const STILL: float = 0.04
const MAX_HEIGHT: float = 7.0
## Columns at both ends where waves flatten out against the bank.
const EDGE: int = 10
## Half the width of a push, in columns.
const PUSH_REACH: int = 4

@export var body_texture: Texture2D
@export var surface_texture: Texture2D
@export var body_opacity: float = 0.42
@export var surface_opacity: float = 0.85

var size: Vector2 = Vector2.ZERO:
	set(value):
		if value == size:
			return
		size = value
		var count: int = ceili(size.x / PIXEL / COLUMN)
		if count != _heights.size():
			_heights.resize(count)
			_speeds.resize(count)
			_calm_down()
		queue_redraw()

var _heights := PackedFloat32Array()
var _speeds := PackedFloat32Array()
var _is_moving: bool = false
var _time: float = 0.0
var _frame: int = 0


func _process(delta: float) -> void:
	_time += delta
	var frame: int = int(_time * FPS) % FRAMES
	if frame != _frame:
		_frame = frame
		queue_redraw()


func _physics_process(_delta: float) -> void:
	if not _is_moving:
		return
	for i in STEPS_PER_TICK:
		_step()
	queue_redraw()


func is_moving() -> bool:
	return _is_moving


## Pushes the surface down at a distance from the left end, in screen pixels.
func push(x: float, strength: float) -> void:
	var center: int = int(x / PIXEL / COLUMN)
	for i in range(maxi(center - PUSH_REACH, 0), mini(center + PUSH_REACH + 1, _speeds.size())):
		_speeds[i] += strength * (1.0 - absf(i - center) / (PUSH_REACH + 1.0))
	_is_moving = true


## How far the surface is below its rest line, in screen pixels.
func get_offset_at(x: float) -> float:
	var i: int = int(x / PIXEL / COLUMN)
	return _get_drawn_height(i) * PIXEL if i >= 0 and i < _heights.size() else 0.0


func _step() -> void:
	var count: int = _heights.size()
	var fastest: float = 0.0
	for i in count:
		var height: float = _heights[i]
		var left: float = _heights[i - 1] if i > 0 else height
		var right: float = _heights[i + 1] if i < count - 1 else height
		_speeds[i] = (_speeds[i] + SPREAD * (left + right - 2.0 * height) - STIFFNESS * height) * (1.0 - DAMPING)
	for i in count:
		_heights[i] += _speeds[i]
		fastest = maxf(fastest, maxf(absf(_speeds[i]), absf(_heights[i]) * 0.2))
	if fastest < STILL:
		_calm_down()


func _calm_down() -> void:
	_heights.fill(0.0)
	_speeds.fill(0.0)
	_is_moving = false


func _get_drawn_height(column: int) -> int:
	var to_edge: float = mini(column, _heights.size() - 1 - column) / float(EDGE)
	return roundi(clampf(_heights[column], -MAX_HEIGHT, MAX_HEIGHT) * minf(to_edge, 1.0))


func _draw() -> void:
	if body_texture == null or surface_texture == null:
		return
	# Neighboring columns of the same height are drawn as one piece.
	var start: int = 0
	var count: int = _heights.size()
	for i in range(1, count + 1):
		if i == count or (_is_moving and _get_drawn_height(i) != _get_drawn_height(start)):
			_draw_piece(start * COLUMN, minf(i * COLUMN, size.x / PIXEL), _get_drawn_height(start))
			start = i


func _draw_piece(from: float, to: float, height: int) -> void:
	var width: float = to - from
	var depth: float = size.y / PIXEL - height
	if depth > 0.0:
		var body := Rect2(from, height, width, depth)
		draw_texture_rect_region(body_texture, Rect2(body.position * PIXEL, body.size * PIXEL), body, Color(1, 1, 1, body_opacity))
	var line := Rect2(from, height - FRAME_HEIGHT * 0.5, width, FRAME_HEIGHT)
	draw_texture_rect_region(
		surface_texture, Rect2(line.position * PIXEL, line.size * PIXEL),
		Rect2(from, _frame * FRAME_HEIGHT, width, FRAME_HEIGHT), Color(1, 1, 1, surface_opacity)
	)
