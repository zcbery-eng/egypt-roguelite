class_name RegionData
extends Resource
## One region of a run: which rooms it can use, and how many of them.

@export var display_name: String = ""
## Always the first room. Leave empty to begin with a middle room.
@export var first_room: PackedScene
## Rooms that can come in between, easiest first. A run keeps their order.
@export var middle_rooms: Array[PackedScene] = []
## How many middle rooms a run uses.
@export var middle_count: int = 2
## Always the last rooms, in this order.
@export var last_rooms: Array[PackedScene] = []


## The first room, some middle rooms at random from easiest to hardest, and the last ones.
func pick_rooms() -> Array[PackedScene]:
	var picks: Array = range(middle_rooms.size())
	picks.shuffle()
	picks = picks.slice(0, mini(middle_count, picks.size()))
	picks.sort()
	var picked: Array[PackedScene] = []
	if first_room != null:
		picked.append(first_room)
	for index: int in picks:
		picked.append(middle_rooms[index])
	picked.append_array(last_rooms)
	return picked
