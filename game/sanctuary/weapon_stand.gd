class_name WeaponStand
extends Station
## Holds one weapon for the player to take.
##
## The stand is empty while the player carries its weapon, and shows a shadow of
## it until it is bought. Sanctuary decides what taking one does.

signal taken(weapon: WeaponData)

const LOCKED_COLOR: Color = Color(0.36, 0.33, 0.34)

@export var weapon: WeaponData

var is_empty: bool = false

@onready var _weapon_sprite: Sprite2D = $Weapon


func _ready() -> void:
	super()
	_weapon_sprite.texture = weapon.stand_sprite
	used.connect(_on_used)
	refresh()


func set_empty(value: bool) -> void:
	is_empty = value
	refresh()


## Call after something is bought.
func refresh() -> void:
	_weapon_sprite.visible = not is_empty
	_weapon_sprite.self_modulate = LOCKED_COLOR if is_locked() else Color.WHITE
	var hint: String = "Press up to take"
	if is_locked():
		hint = "Sold at the shrine"
	elif is_empty:
		hint = "In your hands"
	set_prompt(weapon.title, weapon.description, hint)


func is_locked() -> bool:
	return not Progress.is_unlocked(weapon.unlock_id)


func _on_used() -> void:
	if not is_empty and not is_locked():
		taken.emit(weapon)
