class_name WeaponStand
extends Area2D
## Holds one weapon the player can take by pressing up in front of it.
##
## The stand is empty while the player carries its weapon. Sanctuary decides what
## taking one does.

signal taken(weapon: WeaponData)

const FADE_TIME: float = 0.12

@export var weapon: WeaponData

var is_empty: bool = false
var _fade: Tween

@onready var _weapon_sprite: Sprite2D = $Weapon
@onready var _prompt: Control = $Prompt
@onready var _hint_label: Label = $Prompt/HintLabel


func _ready() -> void:
	_weapon_sprite.texture = weapon.stand_sprite
	($Prompt/TitleLabel as Label).text = weapon.title
	($Prompt/DescriptionLabel as Label).text = weapon.description
	_prompt.modulate.a = 0.0
	body_entered.connect(_show_prompt.bind(true).unbind(1))
	body_exited.connect(_show_prompt.bind(false).unbind(1))


func _physics_process(_delta: float) -> void:
	# The action's large deadzone ignores a slightly raised stick while running.
	if Input.is_action_just_pressed("move_up") and not is_empty and has_overlapping_bodies():
		taken.emit(weapon)


func set_empty(value: bool) -> void:
	is_empty = value
	_weapon_sprite.visible = not value
	_hint_label.text = "In your hands" if value else "Press up to take"


func _show_prompt(is_shown: bool) -> void:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_prompt, "modulate:a", 1.0 if is_shown else 0.0, FADE_TIME)
