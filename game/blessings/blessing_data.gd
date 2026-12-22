class_name BlessingData
extends CardData
## Read-only definition of one blessing. Its title is the god's name.

## Health restored at once. Not offered to a player at full health.
@export var heal: int = 0
## Scene with a BlessingEffect root that lasts for the rest of the run. Optional.
@export var effect: PackedScene
## Id of the unlock that must be bought before it is offered. Empty for none.
@export var unlock_id: StringName
