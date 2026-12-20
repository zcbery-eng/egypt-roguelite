class_name WeaponData
extends Resource
## Read-only definition of a weapon.

@export var display_name: String = ""
## Light attacks in order. Needs at least one.
@export var light_combo: Array[AttackData] = []
@export var heavy_attack: AttackData
## Light attack made while holding down in the air. Optional.
@export var down_attack: AttackData
