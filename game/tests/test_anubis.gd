extends "res://tests/test_case.gd"
## Anubis: each attack and how to avoid it, his second phase, and yielding.

const AS := Anubis.State
const MOVE := Anubis.Move
const FLOOR_Y: float = 960.0
const DANGER: Array[int] = [AS.SWEEP, AS.THRUST, AS.PLUNGE]

var r: Run
var p: Player
var a: Anubis


# His hall, with him resting for as long as the check likes
func fresh(player_x: float = 1200.0, anubis_x: float = 1800.0, second_phase: bool = false) -> void:
	release()
	var rooms: Array[String] = ["judgement/hall_of_judgement"]
	r = open_run(0, 0, rooms)
	await ticks(3)
	p = r.get_node("Player")
	a = r.room.get_node("Enemies/Anubis")
	p.global_position = Vector2(player_x, FLOOR_Y)
	a.global_position = Vector2(anubis_x, FLOOR_Y)
	a.is_second_phase = second_phase
	a._enter_state(AS.REST)
	a._state_timer = 1000.0
	a.spacing = 9999.0
	await ticks(2)


func chain(moves: Array) -> void:
	a._chain.assign(moves)
	a._next_move()


func until(states: Array, limit: int = 240) -> bool:
	for i in limit:
		if a.get_state() in states:
			return true
		await physics_frame
	return false


func hit(damage: int) -> void:
	var blow := AttackData.new()
	blow.damage = damage
	blow.stagger_power = 3
	blow.hit_stop = 0.0
	(a.get_node("Hurtbox") as Hurtbox).receive_hit(blow, 1.0)


func shadows() -> Array:
	return r.room.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is AnubisShadow)


# How many of the given delays after a strike's warning avoid it entirely
func windows(move: int, act: String, from_x: float, delays: Array) -> Array:
	var good: Array = []
	for delay: int in delays:
		await fresh(from_x)
		chain([move])
		await until([AS.SWEEP_WINDUP, AS.THRUST_WINDUP, AS.HANG])
		await ticks(delay)
		var way: String = "move_right" if a.global_position.x > p.global_position.x else "move_left"
		if act == "retreat":
			way = "move_left" if way == "move_right" else "move_right"
		Input.action_press(way)
		if act == "jump":
			Input.action_press("jump")
			await ticks(20)
		elif act == "dodge":
			await tap("dodge")
		else:
			await ticks(20)
		await until([AS.RECOVER])
		release()
		if p.health.current == 100:
			good.append(delay)
	return good


func run() -> void:
	await check_waking()
	await check_attacks()
	await check_avoiding()
	await check_shadow_step()
	await check_second_phase()
	await check_choices()
	await check_yielding()


func check_waking() -> void:
	release()
	var rooms: Array[String] = ["judgement/hall_of_judgement"]
	r = open_run(0, 0, rooms)
	await ticks(60)
	p = r.get_node("Player")
	a = r.room.get_node("Enemies/Anubis")
	var bar: BossBar = a.get_node("BossBar")
	check("he waits while the player stands at the entrance", a.get_state() == AS.WAITING and not bar.visible and r.room.is_sealed(), str(a.get_state()))
	p.global_position.x = 1000
	await ticks(3)
	check("coming closer begins the test", a.get_state() == AS.WAKING and bar.visible and (bar.get_node("Name") as Label).text == "Anubis", str(a.get_state()))
	check("he then rests before attacking", await until([AS.REST]) and p.health.current == 100, str(p.health.current))
	check("and attacks by himself", await until([AS.SWEEP_WINDUP, AS.THRUST_WINDUP, AS.VANISHED]), str(a.get_state()))


func check_attacks() -> void:
	for entry: Array in [["sweep", MOVE.SWEEP, 1600.0, 16], ["thrust", MOVE.THRUST, 1350.0, 18], ["ambush", MOVE.AMBUSH, 1200.0, 16], ["plunge", MOVE.PLUNGE, 1200.0, 20]]:
		await fresh(entry[2])
		chain([entry[1]])
		await until([AS.SWEEP_WINDUP, AS.THRUST_WINDUP, AS.HANG])
		var warning: int = 0
		while a.get_state() not in DANGER and warning < 200:
			warning += 1
			await physics_frame
		await until([AS.RECOVER])
		check("the %s warns first, then hits once" % entry[0], warning >= 28 and p.health.current == 100 - entry[3], "%d ticks, health %d" % [warning, p.health.current])
	await fresh(1450)
	chain([MOVE.SWEEP])
	await until([AS.RECOVER])
	check("a few steps back is out of the sweep's reach", p.health.current == 100, str(p.health.current))
	# After his chain he is harmless to touch for a good while
	await fresh(1400)
	chain([MOVE.SWEEP])
	await until([AS.RECOVER])
	p.global_position.x = a.global_position.x
	var opening: int = 0
	var lowest: int = 100
	while a.get_state() == AS.RECOVER and opening < 200:
		opening += 1
		lowest = p.health.current
		await physics_frame
	check("the opening after is safe and long enough to strike", opening >= 40 and lowest == 100, "%d ticks, health %d" % [opening, lowest])
	a._state_timer = 1000.0
	await ticks(10)
	check("touching him at other times hurts", p.health.current == 92, str(p.health.current))


func check_avoiding() -> void:
	var all: Array = range(0, 42, 4)
	var found: Array = await windows(MOVE.THRUST, "jump", 1350.0, all)
	check("a jump clears the thrust", found.size() >= 3, "%s ticks into the warning" % [found])
	found = await windows(MOVE.THRUST, "dodge", 1350.0, all)
	check("so does dodging through it", found.size() >= 2, "%s" % [found])
	found = await windows(MOVE.SWEEP, "dodge", 1600.0, range(0, 34, 3))
	check("dodging through the sweep avoids it", found.size() >= 3, "%s" % [found])
	found = await windows(MOVE.SWEEP, "retreat", 1600.0, range(0, 34, 4))
	check("so does stepping back", found.size() >= 2, "%s" % [found])
	found = await windows(MOVE.AMBUSH, "dodge", 1200.0, range(0, 36, 3))
	check("the ambush leaves time to dodge", found.size() >= 3, "%s" % [found])
	found = await windows(MOVE.PLUNGE, "walk", 1200.0, range(0, 30, 4))
	check("walking out from under the plunge avoids it", found.size() >= 4, "%s" % [found])


func check_shadow_step() -> void:
	await fresh()
	chain([MOVE.AMBUSH])
	await ticks(3)
	var before: int = a.health.current
	hit(50)
	check("gone into shadow, he can be neither seen nor hit", not a._visual.visible and a.health.current == before, str(a.health.current))
	await until([AS.SWEEP_WINDUP])
	check("he returns behind the player, facing them", a.global_position.x < p.global_position.x and a._facing > 0.0 and a._visual.visible, "%.0f, player %.0f" % [a.global_position.x, p.global_position.x])
	await ticks(2)
	hit(50)
	check("and can be hit again", a.health.current == before - 50, str(a.health.current))
	# Wherever the player stands, he reappears inside the hall
	var is_inside: bool = true
	var detail: String = ""
	for spot: Vector2 in [Vector2(130, 960), Vector2(2750, 960), Vector2(420, 700), Vector2(2200, 700), Vector2(1400, 960)]:
		for move: int in [MOVE.AMBUSH, MOVE.PLUNGE]:
			await fresh(spot.x)
			p.global_position = spot
			chain([move])
			await until([AS.SWEEP_WINDUP, AS.HANG])
			var at: Vector2 = a.global_position
			var is_fine: bool = at.x > 134 and at.x < 2746 and at.y - 236 > 114 and at.y <= 961
			await until([AS.RECOVER])
			is_fine = is_fine and absf(a.global_position.y - FLOOR_Y) < 2
			is_inside = is_inside and is_fine
			if not is_fine:
				detail += "%s from %s: %s " % [move, spot, at]
	check("he never appears inside a wall, and always lands on the floor", is_inside, detail)


func check_second_phase() -> void:
	await fresh()
	hit(a.health.max_health / 2)
	await ticks(1)
	check("at half health he pauses to judge", a.get_state() == AS.JUDGING and a.is_second_phase, str(a.get_state()))
	var before: int = a.health.current
	hit(50)
	check("and cannot be hurt meanwhile", a.health.current == before, str(a.health.current))
	await fresh(1350, 1800, true)
	p.health.max_health = 1000
	p.health.restore()
	chain([MOVE.THRUST])
	await until([AS.RECOVER])
	for i in 40:
		if not shadows().is_empty(): break
		await physics_frame
	check("his shadow follows his thrust", shadows().size() == 1, str(shadows().size()))
	var shadow: AnubisShadow = shadows()[0]
	check("from the other side of the player", shadow.facing == -a._facing and shadow.facing == signf(p.global_position.x - shadow.global_position.x), "%.0f, player %.0f" % [shadow.global_position.x, p.global_position.x])
	await ticks(100)
	check("then fades", shadows().is_empty(), str(shadows().size()))
	# Two jumps clear both
	await fresh(1350, 1800, true)
	chain([MOVE.THRUST])
	# Touching him hurts again from the moment he rests, so look just before that
	var left: int = 0
	for i in 200:
		if a.get_state() == AS.REST: break
		left = p.health.current
		var is_coming: bool = a.get_state() == AS.THRUST_WINDUP and a._state_timer < 0.12
		for one: AnubisShadow in shadows():
			is_coming = is_coming or (one._state == AnubisShadow.State.WINDUP and one._timer < 0.12)
		if is_coming: Input.action_press("jump")
		elif p.velocity.y > 0.0: Input.action_release("jump")
		await physics_frame
	release()
	check("he waits for his shadow before moving on", a.get_state() == AS.REST and shadows().is_empty(), str(a.get_state()))
	check("two well-timed jumps avoid him and his shadow", left == 100, str(left))
	# Keep walking under a double plunge
	await fresh(1000, 1800, true)
	chain([MOVE.PLUNGE])
	await until([AS.HANG])
	Input.action_press("move_right")
	await ticks(130)
	release()
	check("walking on avoids both plunges", p.health.current == 100, str(p.health.current))
	await fresh(1600, 1800, true)
	p.health.max_health = 1000
	p.health.restore()
	chain([MOVE.SWEEP, MOVE.BACK_SWEEP, MOVE.THRUST])
	var strikes: int = 0
	var was_striking: bool = false
	for i in 240:
		await physics_frame
		var is_striking: bool = a.get_state() in DANGER
		if is_striking and not was_striking: strikes += 1
		was_striking = is_striking
		if a.get_state() == AS.RECOVER: break
	check("he chains three strikes before pausing", strikes == 3 and a.get_state() == AS.RECOVER, str(strikes))


func check_choices() -> void:
	var seen: Dictionary = {}
	var repeats: int = 0
	await fresh()
	for phase: bool in [false, true]:
		a.is_second_phase = phase
		for distance: float in [150.0, 500.0, 900.0]:
			a.global_position.x = p.global_position.x + distance
			for i in 60:
				var picked: Array[Anubis.Move] = a._pick_chain()
				if picked[0] == a._last_opener: repeats += 1
				a._last_opener = picked[0]
				seen["%s %d %s" % [phase, distance, picked]] = true
	check("he varies his chains and never opens the same way twice", seen.size() >= 14 and repeats == 0, "%d chains" % seen.size())
	p.global_position = Vector2(420, 700)
	var is_plunge: bool = true
	for i in 20:
		is_plunge = is_plunge and a._pick_chain()[0] == MOVE.PLUNGE
	check("a player on a ledge is struck from above", is_plunge, "ok")


func check_yielding() -> void:
	await fresh(1350, 1800, true)
	chain([MOVE.THRUST])
	for i in 100:
		if not shadows().is_empty(): break
		await physics_frame
	p.health.max_health = 1000
	p.health.restore()
	hit(a.health.current)
	await ticks(2)
	check("defeated, he yields and speaks", a.get_state() == AS.YIELDED and (a.get_node("Words") as Label).visible and not (a.get_node("BossBar") as BossBar).visible, str(a.get_state()))
	check("the hall is cleared and unsealed", r.room.is_cleared() and not r.room.is_sealed(), "ok")
	await ticks(30)
	var before: int = p.health.current
	check("his shadow goes with him", shadows().is_empty(), str(shadows().size()))
	p.global_position.x = a.global_position.x
	await ticks(60)
	check("kneeling, he is harmless", p.health.current == before and is_instance_valid(a), str(p.health.current))
	await ticks(150)
	check("then he is gone", not is_instance_valid(a), "ok")
	# Beaten in the air, he still comes down to kneel
	await fresh()
	chain([MOVE.PLUNGE])
	await until([AS.HANG])
	await ticks(3)
	hit(a.health.current)
	await ticks(60)
	check("beaten in the air, he lands to kneel", absf(a.global_position.y - FLOOR_Y) < 2 and a._visual.visible, str(a.global_position))
