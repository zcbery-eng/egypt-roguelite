class_name DeathScreen
extends CanvasLayer
## The world goes dark around the fallen player, who turns into spirit light.
## Ends in black. The sanctuary carries on from there.

signal _finished

## The fall is seen first, then the dark.
const DARKEN_DELAY: float = 0.25
const DARKEN_TIME: float = 1.0
const NOTICE_HOLD: float = 1.3
const LIGHT_TIME: float = 1.4
const SKIP_ACTIONS: Array[StringName] = [&"jump", &"light_attack", &"heavy_attack", &"dodge", &"pause"]

var _visual: Sprite2D
var _can_skip: bool = false

@onready var _dark: ColorRect = $Dark
## Follows the camera, so what is on it stays where it is in the room.
@onready var _stage: CanvasLayer = $Stage
@onready var _double: Sprite2D = $Stage/Double
@onready var _light: SpiritLight = $Stage/SpiritLight
@onready var _notice: Notice = $NoticeLayer/Notice


func _ready() -> void:
	_dark.color.a = 0.0
	_stage.hide()
	set_physics_process(false)
	_notice.closed.connect(_finished.emit)


func _physics_process(_delta: float) -> void:
	_copy_player()
	if _can_skip and SKIP_ACTIONS.any(func(action: StringName) -> bool: return Input.is_action_just_pressed(action)):
		_can_skip = false
		_notice.close()


## Shows a double of the player in front of the dark. Returns once all is black.
func play(visual: Sprite2D) -> void:
	_visual = visual
	await get_tree().create_timer(DARKEN_DELAY).timeout
	_copy_player()
	_double.reset_physics_interpolation()
	_light.reset_physics_interpolation()
	_stage.show()
	set_physics_process(true)
	var tween: Tween = create_tween()
	tween.tween_property(_dark, "color:a", 1.0, DARKEN_TIME)
	await tween.finished
	_can_skip = true
	_light.shine(LIGHT_TIME)
	_notice.announce("You Have Fallen", "", NOTICE_HOLD)
	await _finished
	_stage.hide()


func _copy_player() -> void:
	_double.global_transform = _visual.global_transform
	_double.texture = _visual.texture
	_double.hframes = _visual.hframes
	_double.vframes = _visual.vframes
	_double.frame = _visual.frame
	_double.flip_h = _visual.flip_h
	_light.position = _double.position + Vector2.DOWN * Player.FEET_BELOW_VISUAL
	_light.scale.x = -1.0 if _double.flip_h else 1.0
