class_name BlessingCard
extends Control
## One blessing on offer. Shows itself raised and bright while selected.

signal pointed_at
signal clicked

const SELECTED_LIFT: float = 12.0

@onready var _frame: Sprite2D = $Frame
@onready var _icon: Sprite2D = $Icon
@onready var _god_label: Label = $GodLabel
@onready var _description_label: Label = $DescriptionLabel
@onready var _top: float = position.y


func _ready() -> void:
	mouse_entered.connect(pointed_at.emit)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit()


func show_blessing(blessing: BlessingData) -> void:
	_icon.texture = blessing.icon
	_god_label.text = blessing.god
	_description_label.text = blessing.description


func set_selected(is_selected: bool) -> void:
	_frame.frame = 1 if is_selected else 0
	position.y = _top - (SELECTED_LIFT if is_selected else 0.0)
	modulate = Color.WHITE if is_selected else Color(0.72, 0.72, 0.72)
