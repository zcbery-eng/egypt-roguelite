class_name WeaponStand
extends Station
## Holds one weapon for the player to take.
##
## The weapon floats above a stone lotus. The stand is empty while the player carries its weapon, and shows a shadow of
## it until it is bought. Sanctuary decides what taking one does.

signal taken(weapon: WeaponData)

const LOCKED_COLOR: Color = Color(0.36, 0.33, 0.34)
## Brightness of the light in the lotus with a weapon to take, and without.
const LIGHT: float = 1.0
const DIM_LIGHT: float = 0.35
const FLOAT_HEIGHT: float = 6.0
const FLOAT_TIME: float = 3.2
## One art pixel. Floating in whole ones keeps the weapon on the pixel grid.
const PIXEL: float = 3.0

@export var weapon: WeaponData

var is_empty: bool = false

var _time: float = 0.0

@onready var _weapon_sprite: Sprite2D = $Weapon
@onready var _light: Sprite2D = $Light
@onready var _rest_y: float = _weapon_sprite.position.y


func _ready() -> void:
	super()
	_weapon_sprite.texture = weapon.stand_sprite
	used.connect(_on_used)
	# Neighbors float out of step.
	_time = global_position.x * 0.01
	refresh()


func _process(delta: float) -> void:
	_time += delta
	_weapon_sprite.position.y = _rest_y + snappedf(sin(_time * TAU / FLOAT_TIME) * FLOAT_HEIGHT, PIXEL)


func set_empty(value: bool) -> void:
	is_empty = value
	refresh()


## Call after something is bought.
func refresh() -> void:
	_weapon_sprite.visible = not is_empty
	_weapon_sprite.self_modulate = LOCKED_COLOR if is_locked() else Color.WHITE
	_light.modulate.a = DIM_LIGHT if is_empty or is_locked() else LIGHT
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
