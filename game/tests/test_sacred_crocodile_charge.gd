extends "res://tests/sacred_crocodile_test_case.gd"
## Every way to avoid Petsuchos's charge and its leap from the floor.


# The way back is announced as well, and can be jumped over like the first
func check_return() -> void:
	var good: Array[int] = []
	var warning: int = 0
	for distance: int in range(240, 640, 50):
		await fresh(false, Vector2(600, 760), 1500)
		c._start_move(MOVE.CHARGE)
		await until([CS.CHARGE])
		await until([CS.CHARGE_WINDUP])
		p.global_position = on_floor(1000)
		warning = 0
		while c.get_state() == CS.CHARGE_WINDUP and warning < 200:
			warning += 1
			await physics_frame
		while c.get_state() == CS.CHARGE and c.global_position.x < p.global_position.x - distance:
			await physics_frame
		Input.action_press("jump")
		await until([CS.DAZED])
		release()
		if p.health.current == 100:
			good.append(distance)
	check("the way back is announced", warning >= 28, "%d ticks" % warning)
	check("and can be jumped over", good.size() >= 3, "from %s pixels away" % [good])


# After a charge it comes to the player, rather than charging again from afar
func check_chase() -> void:
	await fresh(false, on_floor(500), 2600)
	c._last_move = MOVE.CHARGE
	c._moves_since_charge = 0
	c._state_timer = 0.0
	c.spacing = 330.0
	await ticks(30)
	var gap: float = c.global_position.x - p.global_position.x
	check("after a charge it runs towards a distant player", c.get_state() == CS.REST and gap < 1950, "%.0f away" % gap)
	p.global_position.x = c.global_position.x - 420
	await until(WARNINGS)
	check("and bites once it is close", c.get_state() == CS.BITE_WINDUP, str(c.get_state()))
	await fresh(false, on_floor(300), 2600)
	c.approach_speed = 0.0
	c._last_move = MOVE.CHARGE
	c._state_timer = 0.0
	var chased: int = 0
	while c.get_state() == CS.REST and chased < 400:
		chased += 1
		await physics_frame
	check("but charges at a player it cannot catch", c.get_state() == CS.CHARGE_WINDUP and absf(chased / 60.0 - c.chase_time) < 0.1, "after %.1f s" % (chased / 60.0))


func run() -> void:
	var early: Array = range(0, 40, 5)
	await check_return()
	await check_chase()
	for entry: Array in [
		["jumping over the charge", false, on_floor(1000), 1900.0, MOVE.CHARGE, "jump", range(50, 90, 3), 4],
		["dodging through the charge", false, on_floor(1000), 1900.0, MOVE.CHARGE, "dodge", range(60, 100, 3), 3],
		["walking away from a leap", false, HIGH_LEDGE, 1500.0, MOVE.LEAP, "walk away", early, 4],
	]:
		var found: Array = await windows(entry[1], entry[2], entry[3], entry[4], entry[5], entry[6])
		check("%s avoids it" % entry[0], found.size() >= entry[7], "%s ticks into the warning" % [found])
