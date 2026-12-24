class_name Notice
extends Control
## Announces something at the top of the screen: a winged sun opens above the
## title, and folds away again by itself.

signal closed

const OPEN_TIME: float = 0.45
const HOLD_TIME: float = 2.2
const CLOSE_TIME: float = 0.4
## The text comes a little after the wings, rising into place.
const TEXT_DELAY: float = 0.15
const TEXT_RISE: float = 18.0
## One art pixel. Everything moves in whole ones.
const PIXEL: float = 3.0

@export var sun: Texture2D
## The right one. Its root is on its left.
@export var wing: Texture2D
@export var title_color: Color = Color(0.969, 0.863, 0.627)

var _tween: Tween
## How far the wings are open, from 0.0 to 1.0.
var _opened: float = 0.0

@onready var _title: Label = $Text/TitleLabel
@onready var _subtitle: Label = $Text/SubtitleLabel
@onready var _text: Control = $Text
@onready var _text_y: float = _text.position.y
@onready var _left_wing: Sprite2D = $LeftWing
@onready var _right_wing: Sprite2D = $RightWing


func _ready() -> void:
	($Sun as Sprite2D).texture = sun
	_left_wing.texture = wing
	_right_wing.texture = wing
	_title.add_theme_color_override("font_color", title_color)
	hide()


func announce(title: String, subtitle: String = "", hold_time: float = HOLD_TIME) -> void:
	dismiss()
	_title.text = title
	_subtitle.text = subtitle
	modulate.a = 0.0
	_text.modulate.a = 0.0
	_open_wings(0.0)
	show()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, OPEN_TIME * 0.5)
	_tween.parallel().tween_method(_open_wings, 0.0, 1.0, OPEN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_method(_raise_text, 0.0, 1.0, OPEN_TIME).set_delay(TEXT_DELAY)
	_tween.tween_interval(hold_time)
	_tween.tween_callback(close)


## Folds the notice away. Happens by itself after a while.
func close() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_open_wings, _opened, 0.0, CLOSE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(self, "modulate:a", 0.0, CLOSE_TIME)
	_tween.tween_callback(hide)
	_tween.tween_callback(closed.emit)


## Takes the notice away at once.
func dismiss() -> void:
	if _tween != null:
		_tween.kill()
	hide()


# The wings slide out from behind the sun, tips first.
func _open_wings(amount: float) -> void:
	_opened = amount
	var picture: Vector2 = wing.get_size()
	var width: float = roundf(picture.x * amount)
	for side: Sprite2D in [_left_wing, _right_wing]:
		side.region_rect = Rect2(picture.x - width, 0.0, width, picture.y)
	_left_wing.position.x = _right_wing.position.x - (width + 1.0) * PIXEL


func _raise_text(amount: float) -> void:
	_text.modulate.a = amount
	_text.position.y = _text_y + snappedf(TEXT_RISE * (1.0 - amount), PIXEL)
