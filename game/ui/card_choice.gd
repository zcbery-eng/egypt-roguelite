class_name CardChoice
extends CanvasLayer
## Offers up to three cards while the game is paused.

signal _chosen(index: int)

const CARD_WIDTH: float = 360.0
const CARD_GAP: float = 60.0
## Ignores confirming at first, so a press meant for the game picks nothing.
const CONFIRM_DELAY: float = 0.35

var _options: Array[CardData] = []
var _selected: int = 0
var _delay_timer: float = 0.0

@onready var _title_label: Label = $Title
@onready var _cards: Array[ChoiceCard] = [$Card1, $Card2, $Card3]


func _ready() -> void:
	hide()
	set_process(false)
	for i: int in _cards.size():
		_cards[i].pointed_at.connect(_select.bind(i))
		_cards[i].clicked.connect(_confirm.bind(i))


func _process(delta: float) -> void:
	_delay_timer = maxf(_delay_timer - delta, 0.0)
	if Input.is_action_just_pressed("move_right"):
		_select((_selected + 1) % _options.size())
	elif Input.is_action_just_pressed("move_left"):
		_select(posmod(_selected - 1, _options.size()))
	elif Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept"):
		_confirm(_selected)


## Shows the options and waits. Returns the index of the chosen one.
## Takes any array of CardData with at least one entry.
func choose(title: String, options: Array, selected: int = 0) -> int:
	_title_label.text = title
	_options.assign(options)
	_delay_timer = CONFIRM_DELAY
	var width: float = options.size() * (CARD_WIDTH + CARD_GAP) - CARD_GAP
	for i: int in _cards.size():
		_cards[i].visible = i < options.size()
		if _cards[i].visible:
			_cards[i].position.x = (1920.0 - width) / 2.0 + i * (CARD_WIDTH + CARD_GAP)
			_cards[i].show_card(_options[i])
	_select(selected)
	show()
	set_process(true)
	var index: int = await _chosen
	set_process(false)
	hide()
	return index


func _select(index: int) -> void:
	_selected = index
	for i: int in _cards.size():
		_cards[i].set_selected(i == index)


func _confirm(index: int) -> void:
	if visible and _delay_timer <= 0.0:
		_chosen.emit(index)
