class_name Shrine
extends Station
## Sells permanent unlocks for ankhs. Sanctuary shows the cards.

const MAX_OFFERS: int = 3

## Everything for sale, in the order it is offered.
@export var unlocks: Array[UnlockData] = []


func _ready() -> void:
	super()
	refresh()


## The next few things the player does not own yet.
func get_offers() -> Array[UnlockData]:
	var offers: Array[UnlockData] = unlocks.filter(
		func(unlock: UnlockData) -> bool: return not Progress.is_unlocked(unlock.id))
	return offers.slice(0, MAX_OFFERS)


## The price, or what must be bought first.
func get_note(unlock: UnlockData) -> String:
	if unlock.requires != null and not Progress.is_unlocked(unlock.requires.id):
		return "Needs %s" % unlock.requires.card.title
	return "%d ankhs" % unlock.price


## Call after something is bought.
func refresh() -> void:
	var is_sold_out: bool = get_offers().is_empty()
	set_prompt("Shrine", "Offer ankhs for gifts that last beyond death.",
		"You own every gift" if is_sold_out else "Press up to make an offering")
