class_name WeaponData
extends CardData
## Read-only definition of a weapon.

## Name used in save files. Never change it once released.
@export var id: StringName
## Id of the unlock that must be bought before it can be taken. Empty for none.
@export var unlock_id: StringName
## The player holding this weapon. Every sheet uses the rows in PlayerVisual.
@export var player_sheet: Texture2D
## The weapon lying on its stand in the sanctuary, 48x28.
@export var stand_sprite: Texture2D
## Light attacks in order. Needs at least one.
@export var light_combo: Array[AttackData] = []
@export var heavy_attack: AttackData
## Light attack made while holding down in the air. Optional.
@export var down_attack: AttackData
