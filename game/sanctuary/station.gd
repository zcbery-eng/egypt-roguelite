class_name Station
extends Area2D
## Something in the sanctuary the player uses by pressing up in front of it.
## Shows its text while they are near.

signal used

const PROMPT_FADE_TIME: float = 0.12

## Raises the text above things taller than usual.
@export var prompt_lift: float = 0.0

var _fade: Tween

@onready var _prompt: Control = $Prompt


func _ready() -> void:
	_prompt.modulate.a = 0.0
	_prompt.position.y -= prompt_lift
	body_entered.connect(_show_prompt.bind(true).unbind(1))
	body_exited.connect(_show_prompt.bind(false).unbind(1))


func _physics_process(_delta: float) -> void:
	# The action's large deadzone ignores a slightly raised stick while running.
	if Input.is_action_just_pressed("move_up") and has_overlapping_bodies():
		used.emit()


func set_prompt(title: String, description: String, hint: String) -> void:
	($Prompt/TitleLabel as Label).text = title
	($Prompt/DescriptionLabel as Label).text = description
	($Prompt/HintLabel as Label).text = hint


func _show_prompt(is_shown: bool) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_prompt, "modulate:a", 1.0 if is_shown else 0.0, PROMPT_FADE_TIME)
