class_name ChoiceCard
extends Control
## One card on offer. Shows itself raised and bright while selected.

signal pointed_at
signal clicked

const SELECTED_LIFT: float = 12.0
const UNAVAILABLE_COLOR: Color = Color(1.0, 0.42, 0.4)

@onready var _frame: Sprite2D = $Frame
@onready var _icon: Sprite2D = $Icon
@onready var _title_label: Label = $TitleLabel
@onready var _description_label: Label = $DescriptionLabel
@onready var _note_label: Label = $NoteLabel
@onready var _top: float = position.y


func _ready() -> void:
	mouse_entered.connect(pointed_at.emit)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit()


## The note appears below the card, in red when the card cannot be chosen.
func show_card(card: CardData, note: String = "", is_available: bool = true) -> void:
	_note_label.text = note
	_note_label.modulate = Color.WHITE if is_available else UNAVAILABLE_COLOR
	_icon.texture = card.icon
	_title_label.text = card.title
	_description_label.text = card.description


func set_selected(is_selected: bool) -> void:
	_frame.frame = 1 if is_selected else 0
	position.y = _top - (SELECTED_LIFT if is_selected else 0.0)
	modulate = Color.WHITE if is_selected else Color(0.72, 0.72, 0.72)
