class_name WeaponData
extends CardData
## Read-only definition of a weapon.

## The player holding this weapon. Every sheet uses the rows in PlayerVisual.
@export var player_sheet: Texture2D
## Light attacks in order. Needs at least one.
@export var light_combo: Array[AttackData] = []
@export var heavy_attack: AttackData
## Light attack made while holding down in the air. Optional.
@export var down_attack: AttackData
