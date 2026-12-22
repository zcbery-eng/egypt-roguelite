class_name CardChoice
extends CanvasLayer
## Offers up to three cards while the game is paused.

signal _chosen(index: int)

const CARD_WIDTH: float = 360.0
const CARD_GAP: float = 60.0
## Ignores confirming at first, so a press meant for the game picks nothing.
const CONFIRM_DELAY: float = 0.35
const LEFT: int = -1

var _options: Array[CardData] = []
var _is_available: Array[bool] = []
var _can_leave: bool = false
var _selected: int = 0
var _delay_timer: float = 0.0

@onready var _title_label: Label = $Title
@onready var _hint_label: Label = $Hint
@onready var _leave_button: Button = $LeaveButton
@onready var _cards: Array[ChoiceCard] = [$Card1, $Card2, $Card3]


func _ready() -> void:
	hide()
	set_process(false)
	_leave_button.pressed.connect(_leave)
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
	elif Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("ui_cancel"):
		_leave()


## Shows the options and waits. Returns the index of the chosen one.
## Takes any array of CardData with at least one entry.
func choose(title: String, options: Array) -> int:
	var is_available: Array[bool] = []
	is_available.resize(options.size())
	is_available.fill(true)
	return await _ask(title, options, [], is_available, false)


## Like choose(), with a note below each card. Unavailable cards cannot be
## chosen, and the player may leave instead, which returns LEFT.
func choose_or_leave(title: String, options: Array, notes: Array[String], is_available: Array[bool]) -> int:
	return await _ask(title, options, notes, is_available, true)


func _ask(title: String, options: Array, notes: Array[String], is_available: Array[bool], can_leave: bool) -> int:
	_title_label.text = title
	_hint_label.text = "Left / Right and Jump, or click" + (". Dodge to leave" if can_leave else "")
	_leave_button.visible = can_leave
	_options.assign(options)
	_is_available = is_available
	_can_leave = can_leave
	_delay_timer = CONFIRM_DELAY
	var width: float = options.size() * (CARD_WIDTH + CARD_GAP) - CARD_GAP
	for i: int in _cards.size():
		_cards[i].visible = i < options.size()
		if _cards[i].visible:
			_cards[i].position.x = (1920.0 - width) / 2.0 + i * (CARD_WIDTH + CARD_GAP)
			_cards[i].show_card(_options[i], notes[i] if i < notes.size() else "", is_available[i])
	_select(0)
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
	if visible and _delay_timer <= 0.0 and _is_available[index]:
		_chosen.emit(index)


func _leave() -> void:
	if visible and _delay_timer <= 0.0 and _can_leave:
		_chosen.emit(LEFT)
