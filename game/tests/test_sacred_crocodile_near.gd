extends "res://tests/sacred_crocodile_test_case.gd"
## Every way to avoid Petsuchos's bite and tail.


func run() -> void:
	var early: Array = range(0, 40, 5)
	for entry: Array in [
		["walking away from the bite", false, on_floor(1320), 1600.0, MOVE.BITE, "walk away", early, 3],
		["dodging through the bite", false, on_floor(1320), 1600.0, MOVE.BITE, "dodge", range(10, 38, 3), 3],
		["jumping over the tail", false, on_floor(1300), 1550.0, MOVE.TAIL, "jump", range(5, 35, 3), 4],
		["walking away from the tail", false, on_floor(1300), 1550.0, MOVE.TAIL, "walk away", early, 2],
	]:
		var found: Array = await windows(entry[1], entry[2], entry[3], entry[4], entry[5], entry[6])
		check("%s avoids it" % entry[0], found.size() >= entry[7], "%s ticks into the warning" % [found])
