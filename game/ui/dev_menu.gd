class_name DevMenu
extends CanvasLayer
## Level select for trying any room directly. Opens with the ~ key.
##
## Works only in debug builds: from the editor, not in an exported release.
## Lists whatever rooms the run's regions hold, so new ones appear by themselves.

const RUN: String = "res://run/run.tscn"
const SANCTUARY: String = "res://sanctuary/sanctuary.tscn"
const COLUMN_WIDTH: float = 440.0
const ROW_HEIGHT: float = 66.0
const TITLE_COLOR: Color = Color(0.965, 0.839, 0.486)

## Turn off while the scene is ending by itself.
var is_enabled: bool = true

## The rows of each column, from left to right.
var _columns: Array[Array] = []
var _selected: Button
var _is_closing: bool = false

@onready var _column_box: HBoxContainer = $Columns


func _ready() -> void:
	hide()
	set_process(OS.is_debug_build())


func _process(_delta: float) -> void:
	if not visible:
		if Input.is_action_just_pressed("dev_menu") and is_enabled and not get_tree().paused:
			_open()
		return
	if _is_closing:
		return
	if Input.is_action_just_pressed("dev_menu") or Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("dodge"):
		_close()
	elif Input.is_action_just_pressed("move_down"):
		_move(0, 1)
	elif Input.is_action_just_pressed("move_up"):
		_move(0, -1)
	elif Input.is_action_just_pressed("move_right"):
		_move(1, 0)
	elif Input.is_action_just_pressed("move_left"):
		_move(-1, 0)
	elif Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept"):
		_selected.pressed.emit()


func _open() -> void:
	get_tree().paused = true
	if _columns.is_empty():
		_build()
	show()
	_select(_columns[0][0])


func _close() -> void:
	_is_closing = true
	# Two ticks later, the closing press no longer counts as a jump or dodge.
	for i: int in 2:
		await get_tree().physics_frame
	_is_closing = false
	hide()
	get_tree().paused = false


func _build() -> void:
	_add_column("Hub")
	_add_row("Sanctuary", _go_to.bind(SANCTUARY))
	# Never enters the tree: only its list of regions is needed.
	var run := (load(RUN) as PackedScene).instantiate() as Run
	for region: RegionData in run.regions:
		_add_column(region.display_name)
		for level: PackedScene in region.get_all_rooms():
			_add_row(level.resource_path.get_file().get_basename().capitalize(), _play.bind(level))
	run.free()


func _add_column(title: String) -> void:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = COLUMN_WIDTH
	box.add_theme_constant_override("separation", 0)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.y = ROW_HEIGHT
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", TITLE_COLOR)
	box.add_child(label)
	_column_box.add_child(box)
	_columns.append([])


func _add_row(text: String, action: Callable) -> void:
	var row := Button.new()
	row.text = text
	row.custom_minimum_size.y = ROW_HEIGHT
	row.focus_mode = Control.FOCUS_NONE
	row.theme_type_variation = &"MenuRow"
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.mouse_entered.connect(_select.bind(row))
	row.pressed.connect(action)
	_column_box.get_child(-1).add_child(row)
	_columns[-1].append(row)


func _move(columns: int, rows: int) -> void:
	var column: int = _columns.find_custom(func(list: Array) -> bool: return _selected in list)
	var row: int = _columns[column].find(_selected)
	var target: Array = _columns[posmod(column + columns, _columns.size())]
	# A shorter column is entered at its last row.
	_select(target[posmod(row + rows, target.size()) if columns == 0 else mini(row, target.size() - 1)])


func _select(row: Button) -> void:
	if _selected != null:
		_selected.theme_type_variation = &"MenuRow"
	_selected = row
	_selected.theme_type_variation = &"MenuRowSelected"


func _play(level: PackedScene) -> void:
	if _is_closing:
		return
	Run.first_level = level
	_go_to(RUN)


func _go_to(scene: String) -> void:
	if _is_closing:
		return
	_is_closing = true
	get_tree().paused = false
	get_tree().change_scene_to_file(scene)
