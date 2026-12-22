class_name WeaponStand
extends Station
## Holds one weapon for the player to take.
##
## The stand is empty while the player carries its weapon. Sanctuary decides what
## taking one does.

signal taken(weapon: WeaponData)

@export var weapon: WeaponData

var is_empty: bool = false

@onready var _weapon_sprite: Sprite2D = $Weapon


func _ready() -> void:
	super()
	_weapon_sprite.texture = weapon.stand_sprite
	used.connect(_on_used)
	set_empty(false)


func set_empty(value: bool) -> void:
	is_empty = value
	_weapon_sprite.visible = not value
	set_prompt(weapon.title, weapon.description, "In your hands" if value else "Press up to take")


func _on_used() -> void:
	if not is_empty:
		taken.emit(weapon)
