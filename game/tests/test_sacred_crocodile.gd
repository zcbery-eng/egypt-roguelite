extends "res://tests/sacred_crocodile_test_case.gd"
## Petsuchos and the Hall of Sobek: the changing water, each attack, the openings
## after them, and the second phase.


func run() -> void:
	await check_waking()
	await check_water()
	await check_attacks()
	await check_openings()
	await check_choices()
	await check_second_phase()
	await check_defeat()


func check_waking() -> void:
	await open_hall()
	await ticks(60)
	var bar: BossBar = c.get_node("BossBar")
	check("it sleeps while the player stands at the entrance", c.get_state() == CS.WAITING and not bar.visible and r.room.is_sealed() and not tide.is_running, str(c.get_state()))
	p.global_position.x = 1000
	await ticks(3)
	check("coming closer wakes it, and starts the water", c.get_state() == CS.WAKING and bar.visible and tide.is_running and (bar.get_node("Name") as Label).text == "Petsuchos", str(c.get_state()))
	check("it attacks by itself, after resting", await until([CS.REST]) and p.health.current == 100 and await until(WARNINGS), str(c.get_state()))


func check_water() -> void:
	await fresh(false, on_floor(400), 2400)
	check("low water is too shallow to swim in", not c.is_swimming() and not p.is_in_water(), str(tide.water.global_position.y))
	tide.start()
	var elapsed: int = 0
	while not tide.is_changing() and elapsed < 1500:
		elapsed += 1
		await physics_frame
	check("it stays low for a while", absf(elapsed / 60.0 - tide.low_time) < 0.2, "%.1f s" % (elapsed / 60.0))
	await ticks(60)
	var pointer: Node2D = tide.pointers[0]
	check("the gauges and spouts announce the change first", tide.water.global_position.y == tide.low_surface and is_equal_approx(pointer.global_position.y, tide.high_surface) and tide.streams[0].visible, "pointer %.0f" % pointer.global_position.y)
	elapsed = 0
	while tide.is_changing() and elapsed < 600:
		elapsed += 1
		await physics_frame
	var bottom: float = tide.water.global_position.y + tide.water.size.y
	check("then the water rises, down to the floor all the way", tide.water.global_position.y == tide.high_surface and bottom == FLOOR_Y and not tide.streams[0].visible, "%.0f to %.0f" % [tide.water.global_position.y, bottom])
	check("the crocodile floats on it and the player is under water", c.is_swimming() and absf(c.global_position.y - 725.0) < 3.0 and p.is_in_water(), "%.0f" % c.global_position.y)
	await ticks(5)
	tide.hurry()
	await ticks(60)
	check("falling water is announced too, without the spouts", is_equal_approx(pointer.global_position.y, tide.low_surface) and not tide.streams[0].visible, "pointer %.0f" % pointer.global_position.y)
	check("when it drains, the crocodile is left lying there", await until([CS.RECOVER]) and absf(c.global_position.y - FLOOR_Y) < 3.0, "%.0f" % c.global_position.y)
	# Everywhere in high water, a normal jump leads on
	await fresh(true, on_floor(600), 2400)
	Input.action_press("jump")
	await ticks(45)
	release()
	await ticks(80)
	check("one jump in high water reaches the low ledges", absf(p.global_position.y - 760.0) < 2.0, str(p.global_position))
	Input.action_press("move_right")
	await ticks(8)
	Input.action_press("jump")
	await ticks(28)
	release()
	await ticks(80)
	check("and another the high ones", absf(p.global_position.y - 560.0) < 2.0, str(p.global_position))


func check_attacks() -> void:
	for entry: Array in [
		["bite", MOVE.BITE, false, on_floor(1300), 1600.0, 16], ["tail", MOVE.TAIL, false, on_floor(1300), 1550.0, 12],
		["charge", MOVE.CHARGE, false, on_floor(1000), 1900.0, 18], ["leap from the floor", MOVE.LEAP, false, HIGH_LEDGE, 1500.0, 18],
		["surge", MOVE.SURGE, true, on_floor(1200), 1800.0, 16], ["leap from the water", MOVE.LEAP, true, HIGH_LEDGE, 1500.0, 18],
	]:
		await fresh(entry[2], entry[3], entry[4])
		c.charge_returns = 0
		if entry[1] == MOVE.TAIL:
			c._set_facing(-c._facing)
		c._start_move(entry[1])
		await until(WARNINGS)
		var warning: int = 0
		while c.get_state() not in DANGER and warning < 200:
			warning += 1
			await physics_frame
		await until(PAUSES)
		check("the %s warns first, then hits once" % entry[0], warning >= 30 and p.health.current == 100 - entry[5], "%d ticks, health %d" % [warning, p.health.current])


func check_openings() -> void:
	# The player stands on a low ledge, out of the charge's way
	await fresh(false, Vector2(600, 760), 1500)
	c._start_move(MOVE.CHARGE)
	await until([CS.CHARGE])
	var first: float = c._facing
	await until([CS.CHARGE_WINDUP])
	check("a charge runs until the wall, then turns", c.global_position.x < 260 and c._facing == -first, "%.0f" % c.global_position.x)
	check("and comes back, until the other wall dazes it", await until([CS.DAZED]) and p.health.current == 100 and c.global_position.x > 2600, "%.0f" % c.global_position.x)
	p.global_position = on_floor(c.global_position.x - 60)
	var opening: int = 0
	while c.get_state() == CS.DAZED and opening < 300:
		opening += 1
		await physics_frame
	check("long enough to hit it, and safe to touch", opening > 100 and p.health.current == 100, "%d ticks, health %d" % [opening, p.health.current])
	await ticks(25)
	check("and so is the rest after it", p.health.current == 100 and c.get_state() == CS.REST, str(p.health.current))
	c._start_move(MOVE.BITE)
	await ticks(12)
	check("the start of a warning leaves time to step back", p.health.current == 100, str(p.health.current))
	await ticks(10)
	check("then touching it hurts", c.get_state() == CS.BITE_WINDUP and p.health.current == 94, str(p.health.current))
	await fresh(true, HIGH_LEDGE, 1500)
	c._start_move(MOVE.LEAP)
	await until([CS.LEAP_WINDUP])
	p.global_position.x -= 110
	await until([CS.LEAP])
	await ticks(12)
	var before: int = c.health.current
	var blade: Hitbox = Hitbox.new()
	blade.collision_mask = 16
	blade.collide_with_areas = true
	blade.enabled = false
	p.add_child(blade)
	blade.begin_swing(p.combat.weapon.heavy_attack, 1.0)
	blade.strike()
	check("in the middle of a leap its upright body can be hit", c.health.current < before, "%d of %d" % [c.health.current, before])
	await until([CS.RECOVER])
	await ticks(10)
	var floating: float = c.global_position.y
	check("after it, it floats at the surface", absf(floating - 725.0) < 3.0 and c._state_timer > 1.0, "%.0f" % floating)
	# From the ledge above, a swing down reaches its back
	c._state_timer = 1000.0
	p.global_position = Vector2(c.global_position.x, 560)
	await ticks(5)
	before = c.health.current
	Input.action_press("move_down")
	await tap("jump")
	await ticks(6)
	await tap("light_attack")
	await ticks(30)
	release()
	check("and can be struck from a ledge", c.health.current < before, "%d of %d" % [c.health.current, before])


func check_choices() -> void:
	var seen: Dictionary = {}
	await fresh(false, on_floor(1200), 1500)
	for entry: Array in [["near", on_floor(1200), 1], ["far", on_floor(500), 1], ["behind", on_floor(1200), -1], ["ledge", HIGH_LEDGE, 1]]:
		p.global_position = entry[1]
		await ticks(3)
		c._face_player()
		c._set_facing(c._facing * entry[2])
		seen[entry[0]] = {}
		for i in 40:
			c._last_move = c._pick_move()
			seen[entry[0]][c._last_move] = true
	check("in low water it bites or charges, only charging from afar", seen.near.keys().size() == 2 and MOVE.BITE in seen.near and MOVE.CHARGE in seen.near and seen.far.keys() == [MOVE.CHARGE], str(seen))
	check("whips its tail or turns to charge at players behind it", seen.behind.keys().size() == 2 and MOVE.TAIL in seen.behind and MOVE.CHARGE in seen.behind, str(seen.behind))
	check("and leaps only at players above it, on ledges", seen.ledge.keys() == [MOVE.LEAP], str(seen.ledge))
	await check_charging_often()
	await check_leaping_only_up()
	await fresh(true, on_floor(1200), 1700)
	var swimming: Dictionary = {}
	for i in 40:
		c._last_move = c._pick_move()
		swimming[c._last_move] = true
	p.global_position = HIGH_LEDGE
	await ticks(5)
	var dry: Dictionary = {}
	for i in 20:
		dry[c._pick_move()] = true
	check("in high water it surges at swimmers, and leaps only at dry players", swimming.keys() == [MOVE.SURGE] and dry.keys() == [MOVE.LEAP], "%s, %s" % [swimming, dry])


# Against a player who stays on the floor, close to it
func check_charging_often() -> void:
	await fresh(false, on_floor(1200), 1500)
	var charges: int = 0
	var since: int = 0
	var longest: int = 0
	for i in 200:
		c._face_player()
		c._last_move = c._pick_move()
		if c._last_move == MOVE.CHARGE:
			charges += 1
			since = 0
		else:
			since += 1
		c._moves_since_charge = since
		longest = maxi(longest, since)
	p.global_position = HIGH_LEDGE
	c._moves_since_charge = c.max_between_charges
	check("also when the player stays on a ledge", c._pick_move() == MOVE.CHARGE, str(c._pick_move()))
	check("at least every third attack on the ground is a charge", longest <= 2 and charges >= 67, "%d of 200, up to %d between" % [charges, longest])


func check_leaping_only_up() -> void:
	# A player jumping beside it is not above it
	await fresh(false, on_floor(500), 1500)
	Input.action_press("jump")
	await ticks(18)
	var height: float = FLOOR_Y - p.global_position.y
	check("jumping beside it does not make it leap", height > c.LEDGE_HEIGHT and c._pick_move() == MOVE.CHARGE, "%.0f up" % height)
	release()
	# Coming down while it lines up its leap, on the floor and in the water
	for is_high: bool in [false, true]:
		await fresh(is_high, HIGH_LEDGE, 2000)
		c._start_move(MOVE.LEAP)
		await ticks(5)
		var was_lining_up: bool = c.get_state() == CS.APPROACH
		p.global_position = on_floor(900)
		await until(WARNINGS)
		var expected: int = CS.SURGE_WINDUP if is_high else CS.CHARGE_WINDUP
		check("a player who comes down in time is not leapt at in %s water" % ("high" if is_high else "low"), was_lining_up and c.get_state() == expected, str(c.get_state()))
	# The same between the two leaps of the second phase
	await fresh(false, HIGH_LEDGE, 1500, true)
	c._start_move(MOVE.LEAP)
	await until([CS.LEAP])
	p.global_position = on_floor(500)
	check("nor by its second leap, which leaves an opening", await until([CS.APPROACH, CS.RECOVER]) and c.get_state() == CS.RECOVER, str(c.get_state()))


func check_second_phase() -> void:
	await fresh(false, on_floor(1200), 1700)
	tide.start()
	hit(c.health.max_health / 2)
	await ticks(2)
	check("at half health it roars, and the water changes early", c.get_state() == CS.ROARING and c.is_second_phase and tide.is_changing(), str(c.get_state()))
	var before: int = c.health.current
	hit(50)
	check("and cannot be hurt meanwhile", c.health.current == before, str(c.health.current))
	await fresh(false, Vector2(600, 760), 1500, true)
	c._start_move(MOVE.CHARGE)
	var crossings: int = 0
	var was_charging: bool = false
	for i in 900:
		var is_charging: bool = c.get_state() == CS.CHARGE
		crossings += int(is_charging and not was_charging)
		was_charging = is_charging
		if c.get_state() == CS.DAZED:
			break
		await physics_frame
	check("then it charges three times before a wall dazes it", crossings == 3 and c.get_state() == CS.DAZED, str(crossings))
	# Rising water catches it in the middle of a charge
	await fresh(false, HIGH_LEDGE, 1500)
	c._start_move(MOVE.CHARGE)
	await until([CS.CHARGE])
	tide._surface = tide.high_surface
	tide._show_surface()
	await until([CS.DAZED, CS.CHARGE_WINDUP])
	check("rising water ends a charge at the next wall, still on the floor", c.get_state() == CS.DAZED and c.global_position.y > 940, "%.0f" % c.global_position.y)
	await fresh(true, HIGH_LEDGE, 1500, true)
	p.health.max_health = 1000
	p.health.restore()
	c._start_move(MOVE.LEAP)
	var leaps: int = 0
	var was_leaping: bool = false
	for i in 500:
		await physics_frame
		var is_leaping: bool = c.get_state() == CS.LEAP
		if is_leaping and not was_leaping:
			leaps += 1
		was_leaping = is_leaping
		if c.get_state() == CS.RECOVER:
			break
	check("and leaps twice", leaps == 2 and c.get_state() == CS.RECOVER, str(leaps))


func check_defeat() -> void:
	await fresh(true, on_floor(1200), 1700)
	tide.start()
	tide.is_high = true
	hit(c.health.current)
	await ticks(2)
	check("defeated, it goes limp and the hall opens", c.get_state() == CS.DYING and r.room.is_cleared() and not r.room.is_sealed() and not (c.get_node("BossBar") as BossBar).visible, str(c.get_state()))
	p.global_position.x = c.global_position.x
	var health: int = p.health.current
	await ticks(170)
	check("it is harmless while it fades, and sinks with the water", p.health.current == health and tide.water.global_position.y == tide.low_surface and c.global_position.y > 950, "%d, %.0f" % [p.health.current, c.global_position.y])
	await ticks(30)
	check("then it is gone, and the water stays low", not is_instance_valid(c) and not tide.is_running and not tide.is_changing(), "ok")
	# Killed in the middle of a leap, it still falls back
	await fresh(true, HIGH_LEDGE, 1500)
	c._start_move(MOVE.LEAP)
	await until([CS.LEAP])
	await ticks(15)
	hit(c.health.current)
	await ticks(90)
	check("killed in a leap, it falls back into the water", c.global_position.y > 700 and absf(c.velocity.y) < 200, "%.0f" % c.global_position.y)
