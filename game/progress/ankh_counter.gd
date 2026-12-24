class_name AnkhCounter
extends Node2D
## Shows how many ankhs the player has. Flashes when the number changes.

const FLASH_COLOR: Color = Color(1.8, 1.8, 1.8)
const FLASH_TIME: float = 0.3
const COUNT_TIME: float = 1.4

var _shown: int = -1
var _is_counting: bool = false

@onready var _label: Label = $Label


func _ready() -> void:
	Progress.load_once()
	_show_amount(Progress.ankhs)


func _process(_delta: float) -> void:
	if _shown != Progress.ankhs and not _is_counting:
		_show_amount(Progress.ankhs)
		_flash()


## Counts from nothing up to all the player has, starting after the delay.
func count_up(delay: float) -> void:
	if Progress.ankhs == 0:
		return
	_is_counting = true
	_show_amount(0)
	var tween: Tween = create_tween()
	tween.tween_interval(delay)
	tween.tween_method(_show_amount, 0, Progress.ankhs, COUNT_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: _is_counting = false)
	tween.tween_callback(_flash)


func _flash() -> void:
	modulate = FLASH_COLOR
	create_tween().tween_property(self, "modulate", Color.WHITE, FLASH_TIME)


func _show_amount(amount: int) -> void:
	_shown = amount
	_label.text = str(_shown)
