class_name BlessingData
extends Resource
## Read-only definition of one blessing: what its card says and what it does.

@export var god: String = ""
## Keep the numbers in step with the effect's own settings.
@export_multiline var description: String = ""
@export var icon: Texture2D
## Health restored at once. Not offered to a player at full health.
@export var heal: int = 0
## Scene with a BlessingEffect root that lasts for the rest of the run. Optional.
@export var effect: PackedScene
