class_name PauseMenu
extends CanvasLayer
## Pauses the game and offers settings and ways out.
##
## Opens only while nothing else has paused the game, so it never covers a card
## choice or a room change.

## The player confirmed giving up the run. The game is still paused.
signal run_abandoned

const VOLUME_STEP: float = 0.1

## Shows the way back to the sanctuary, and asks before quitting loses the run.
@export var is_in_run: bool = false

## Turn off while the scene is ending by itself.
var is_enabled: bool = true

var _rows: Array[Button] = []
var _selected: int = 0
## The row waiting for a second press, if any.
var _confirming: Button
var _is_closing: bool = false

@onready var _resume: Button = $Panel/Rows/Resume
@onready var _volume: Button = $Panel/Rows/Volume
@onready var _screen: Button = $Panel/Rows/Screen
@onready var _give_up: Button = $Panel/Rows/GiveUp
@onready var _quit: Button = $Panel/Rows/Quit
@onready var _slider: HSlider = $Panel/Rows/Volume/Slider
@onready var _hint_label: Label = $Panel/Hint
@onready var _sample_sound: AudioStreamPlayer = $SampleSound


func _ready() -> void:
	hide()
	_give_up.visible = is_in_run
	_screen.visible = Settings.can_change_screen()
	for row: Button in $Panel/Rows.get_children():
		if row.visible:
			row.mouse_entered.connect(_select.bind(_rows.size()))
			row.pressed.connect(_accept.bind(row))
			_rows.append(row)
	_slider.value_changed.connect(_on_slider_moved)


func _process(_delta: float) -> void:
	if not visible:
		if Input.is_action_just_pressed("pause") and is_enabled and not get_tree().paused:
			_open()
		return
	if _is_closing:
		return
	if Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("dodge"):
		_close()
	elif Input.is_action_just_pressed("move_down"):
		_select((_selected + 1) % _rows.size())
	elif Input.is_action_just_pressed("move_up"):
		_select(posmod(_selected - 1, _rows.size()))
	elif Input.is_action_just_pressed("move_right"):
		_change(1.0)
	elif Input.is_action_just_pressed("move_left"):
		_change(-1.0)
	elif Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept"):
		_accept(_rows[_selected])


func _open() -> void:
	get_tree().paused = true
	show()
	_select(0)


func _close() -> void:
	_is_closing = true
	Settings.save()
	# Two ticks later, the closing press no longer counts as a jump or dodge.
	for i: int in 2:
		await get_tree().physics_frame
	_is_closing = false
	hide()
	get_tree().paused = false


func _select(index: int) -> void:
	if index != _selected:
		_confirming = null
	_selected = index
	_refresh()


func _accept(row: Button) -> void:
	if _is_closing:
		return
	match row:
		_resume:
			_close()
		_screen:
			Settings.set_fullscreen(not Settings.is_fullscreen())
			_refresh()
		_give_up:
			if _is_confirmed(row):
				_leave_with(run_abandoned.emit)
		_quit:
			if not is_in_run or _is_confirmed(row):
				_leave_with(get_tree().quit)


## True on the second press. The first one asks.
func _is_confirmed(row: Button) -> bool:
	if _confirming == row:
		return true
	_confirming = row
	_refresh()
	return false


func _leave_with(action: Callable) -> void:
	is_enabled = false
	_is_closing = true
	hide()
	Settings.save()
	action.call()


func _change(direction: float) -> void:
	if _rows[_selected] == _volume:
		_slider.value += direction * VOLUME_STEP
	elif _rows[_selected] == _screen:
		_accept(_screen)


func _on_slider_moved(value: float) -> void:
	if value == Settings.volume:
		return
	Settings.set_volume(value)
	_sample_sound.play()
	_select(_rows.find(_volume))


func _refresh() -> void:
	_slider.value = Settings.volume
	(_volume.get_node("Value") as Label).text = "%d%%" % roundi(Settings.volume * 100.0)
	(_screen.get_node("Value") as Label).text = "Full screen" if Settings.is_fullscreen() else "Window"
	_give_up.text = "Sure? This run will be lost" if _confirming == _give_up else "Give up the run"
	_quit.text = "Sure? This run will be lost" if _confirming == _quit else "Quit the game"
	for i: int in _rows.size():
		_rows[i].theme_type_variation = &"MenuRowSelected" if i == _selected else &"MenuRow"
	var is_adjustable: bool = _rows[_selected] in [_volume, _screen]
	_hint_label.text = "Left / Right or mouse to change" if is_adjustable else "Up / Down and Jump, or click"
