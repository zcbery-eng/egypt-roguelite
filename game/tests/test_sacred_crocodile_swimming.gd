extends "res://tests/sacred_crocodile_test_case.gd"
## Every way to avoid Petsuchos's attacks in high water.


func run() -> void:
	var early: Array = range(0, 40, 5)
	for entry: Array in [
		["walking away from a leap out of the water", true, HIGH_LEDGE, 1500.0, MOVE.LEAP, "walk away", early, 4],
		["jumping over the surge", true, on_floor(1200), 1800.0, MOVE.SURGE, "jump", range(10, 60, 5), 3],
		["dodging through the surge", true, on_floor(1200), 1800.0, MOVE.SURGE, "dodge", range(36, 72, 3), 3],
	]:
		var found: Array = await windows(entry[1], entry[2], entry[3], entry[4], entry[5], entry[6])
		check("%s avoids it" % entry[0], found.size() >= entry[7], "%s ticks into the warning" % [found])
