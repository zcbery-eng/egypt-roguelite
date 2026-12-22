class_name AnkhCounter
extends Node2D
## Shows how many ankhs the player has. Flashes when the number changes.

const FLASH_COLOR: Color = Color(1.8, 1.8, 1.8)
const FLASH_TIME: float = 0.3

var _shown: int = -1

@onready var _label: Label = $Label


func _ready() -> void:
	Progress.load_once()
	_show_amount()


func _process(_delta: float) -> void:
	if _shown != Progress.ankhs:
		_show_amount()
		modulate = FLASH_COLOR
		create_tween().tween_property(self, "modulate", Color.WHITE, FLASH_TIME)


func _show_amount() -> void:
	_shown = Progress.ankhs
	_label.text = str(_shown)
