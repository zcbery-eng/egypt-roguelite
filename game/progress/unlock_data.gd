class_name UnlockData
extends Resource
## Read-only definition of something the shrine sells for good.

## Name used in save files. Never change it once released.
@export var id: StringName
@export var price: int = 0
## How it is shown. A blessing's own card, for example.
@export var card: CardData
## Must be owned before this can be bought. Optional.
@export var requires: UnlockData
