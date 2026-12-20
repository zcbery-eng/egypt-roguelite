class_name HealthBar
extends Node2D
## A pixel-art health bar. Lost health stays visible briefly, then drains away.
##
## Sizes are in art pixels; set the node's scale to 3.

const EMPTY_COLOR: Color = Color("16110f")
const OUTLINE_COLOR: Color = Color("1a1210")
const LOST_COLOR: Color = Color("f7dca0")
## How long lost health stays before it drains.
const DRAIN_DELAY: float = 0.35
## Share of the whole bar drained per second.
const DRAIN_SPEED: float = 1.2

@export var health: Health
@export var size: Vector2i = Vector2i(24, 2)
@export var fill_color: Color = Color("a82a38")
@export var highlight_color: Color = Color("e8483c")
## Adds a dark outline, for bars without their own frame.
@export var has_outline: bool = true
## Hides the bar at full health and once its owner is defeated.
@export var only_when_hurt: bool = true

var _ratio: float = 1.0
var _lost_ratio: float = 1.0
var _drain_timer: float = 0.0


func _ready() -> void:
	if health != null:
		track(health)


func _process(delta: float) -> void:
	if _lost_ratio <= _ratio:
		return
	_drain_timer -= delta
	if _drain_timer <= 0.0:
		_lost_ratio = maxf(_lost_ratio - DRAIN_SPEED * delta, _ratio)
		_refresh()


## Shows this health from now on.
func track(new_health: Health) -> void:
	health = new_health
	health.changed.connect(_on_health_changed)
	_ratio = float(health.current) / health.max_health
	_lost_ratio = _ratio
	_refresh()


## Filled width in art pixels. Any health left shows at least one.
func get_fill_width() -> int:
	if _ratio <= 0.0:
		return 0
	return maxi(roundi(_ratio * size.x), 1)


func _draw() -> void:
	if has_outline:
		draw_rect(Rect2(-1, -1, size.x + 2, size.y + 2), OUTLINE_COLOR)
	draw_rect(Rect2(0, 0, size.x, size.y), EMPTY_COLOR)
	draw_rect(Rect2(0, 0, roundi(_lost_ratio * size.x), size.y), LOST_COLOR)
	draw_rect(Rect2(0, 0, get_fill_width(), size.y), fill_color)
	draw_rect(Rect2(0, 0, get_fill_width(), maxi(size.y / 4, 1)), highlight_color)


func _on_health_changed(current: int, maximum: int) -> void:
	_ratio = float(current) / maximum
	if _ratio < _lost_ratio:
		_drain_timer = DRAIN_DELAY
	else:
		_lost_ratio = _ratio
	_refresh()


func _refresh() -> void:
	var is_finished: bool = _ratio >= 1.0 or _lost_ratio <= 0.0
	visible = not (only_when_hurt and is_finished)
	queue_redraw()
