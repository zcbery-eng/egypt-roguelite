extends "res://tests/route_test_case.gd"
## The crocodile's ambush, where it can reach, and how to avoid and punish it.

const ST := Enemy.State
## Middle of the colonnade's second shallow, and of the flooded hall's deep pool.
const SHALLOW := Vector2(2180, 957)
const DEEP := Vector2(2800, 1055)

var r: Run
var c: Crocodile


# A temple room with only one crocodile, and the player at the given spot
func fresh(room_name: String, home: Vector2, spot: Vector2) -> void:
	var rooms: Array[String] = ["temple/" + room_name]
	r = open_run(0, 0, rooms)
	await ticks(3)
	p = r.get_node("Player")
	for enemy: Node in r.room.get_node("Enemies").get_children():
		enemy.free()
	c = (load("res://enemies/crocodile/crocodile.tscn") as PackedScene).instantiate()
	c.position = home
	r.room.get_node("Enemies").add_child(c)
	p.global_position = spot
	p.velocity = Vector2.ZERO
	await ticks(2)


func until(state: int, limit: int = 300) -> int:
	for i in limit:
		if c._state == state: return i
		await physics_frame
	return -1


func run() -> void:
	await check_hiding()
	await check_lunge()
	await check_avoiding()
	await check_deep()
	await check_hunting()
	await check_fighting()


func check_hiding() -> void:
	await fresh("colonnade", SHALLOW, Vector2(1880, 700))
	p.global_position = Vector2(240, 900)
	var is_still: bool = true
	for i in 200:
		await physics_frame
		is_still = is_still and c._state == ST.PATROL and c.position.distance_to(SHALLOW) < 1.0 and c._visual.frame_coords.y == EnemyVisual.SheetRow.IDLE
	check("lies still with only its eyes showing", is_still, str(c.position))
	# Standing on the platform right above it, or on land beside its pool, is safe
	await fresh("colonnade", Vector2(2140, 957), Vector2(2140, 620))
	await ticks(200)
	check("ignores a player on the platform above", c._state == ST.PATROL and p.health.current == 100 and p.is_on_floor(), str(p.position))
	await fresh("flooded_hall", Vector2(2600, 1055), Vector2(2440, 960))
	await ticks(200)
	check("ignores a player on land beside it", c._state == ST.PATROL and p.health.current == 100, str(p.position))


func check_lunge() -> void:
	await fresh("colonnade", SHALLOW, SHALLOW + Vector2(-300, 0))
	check("notices a player who wades close", await until(ST.ALERT, 5) >= 0, "ok")
	await until(ST.WINDUP)
	var warning: int = await until(ST.STRIKE)
	check("warns for 0.55 s", absi(warning - 33) <= 2, "%d ticks" % warning)
	var from: float = c.position.x
	await until(ST.RECOVER)
	check("the lunge hurts a player who stands still, once", p.health.current == 82, str(p.health.current))
	check("and carries it forward", from - c.position.x > 220, "%.0f" % (from - c.position.x))
	var rest: int = await until(ST.CHASE)
	check("open for 1.1 s after", absi(rest - 66) <= 5, "%d ticks" % rest)
	# Past the end of its shallow, over a trench
	await fresh("colonnade", Vector2(2300, 957), Vector2(2140, 620))
	c.notice_range = Vector2.ZERO
	c._set_facing(1.0)
	c._enter_state(ST.STRIKE)
	await ticks(23)
	check("a lunge carries on past the edge of its pool", c.position.x > 2500, str(c.position))


func check_avoiding() -> void:
	var jumps: Array[int] = []
	for k in range(12, 56, 4):
		await fresh("colonnade", SHALLOW, SHALLOW + Vector2(-280, 0))
		await until(ST.WINDUP)
		await ticks(k)
		Input.action_press("jump")
		await ticks(20)
		release()
		await until(ST.RECOVER)
		await ticks(10)
		if p.health.current == 100: jumps.append(k)
	check("one jump clears it, with fair timing", jumps.size() >= 3, "press ticks after warning starts: %s" % [jumps])
	var dodges: Array[int] = []
	for k in range(26, 56, 2):
		await fresh("colonnade", SHALLOW, SHALLOW + Vector2(-280, 0))
		await until(ST.WINDUP)
		await ticks(k)
		Input.action_press("move_right")
		await tap("dodge")
		release()
		await until(ST.RECOVER)
		if p.health.current == 100: dodges.append(k)
	check("dodging through it works", dodges.size() >= 2, "press ticks after warning starts: %s" % [dodges])


func check_deep() -> void:
	await fresh("flooded_hall", DEEP, Vector2(2650, 1160))
	await ticks(1)
	check("floats at the surface of a deep pool", absf(c.position.y - 1055) < 1, str(c.position))
	await fresh("flooded_hall", DEEP, Vector2(2720, 1500))
	check("notices a player at the bottom", await until(ST.ALERT, 5) >= 0, "ok")
	await until(ST.STRIKE)
	var from: Vector2 = c.position
	await until(ST.RECOVER)
	check("its lunge goes down at them", c.position.y - from.y > 120, str(c.position - from))
	p.global_position = Vector2(2300, 957)
	p.velocity = Vector2.ZERO
	await ticks(300)
	check("out of the water, the player is followed at the surface", c._state == ST.CHASE and absf(c.position.y - 1055) < 1 and c.position.x < 2600, str(c.position))
	var health: int = p.health.current
	await ticks(200)
	check("but not attacked", p.health.current == health and c._state == ST.CHASE, str(p.health.current))
	# A player running about the pool never gets it out of the water or stuck
	await fresh("flooded_hall", DEEP, Vector2(2720, 1500))
	p.health.max_health = 100000
	p.health.restore()
	var water := Rect2(2500, 1054, 1001, 447)
	var is_inside: bool = true
	var lunges: int = 0
	var last: int = c._state
	for i in 1500:
		Input.action_press("move_right" if i / 90 % 2 == 0 else "move_left")
		Input.action_release("move_left" if i / 90 % 2 == 0 else "move_right")
		if i % 70 == 0: Input.action_press("jump")
		if i % 70 == 30: Input.action_release("jump")
		await physics_frame
		is_inside = is_inside and water.has_point(c.position)
		if c._state == ST.STRIKE and last != ST.STRIKE: lunges += 1
		last = c._state
	release()
	check("keeps hunting without leaving the water", is_inside and lunges >= 4, "%d lunges" % lunges)


# Wakes it, then puts the player somewhere else and counts ticks until it lunges
func hunt(room_name: String, home: Vector2, spot: Vector2, limit: int = 900) -> int:
	await fresh(room_name, home, spot)
	p.health.max_health = 100000
	p.health.restore()
	c._enter_state(ST.CHASE)
	return await until(ST.STRIKE, limit)


func check_hunting() -> void:
	# Each spot is out of its sight or in other water
	var hunts: Array[Array] = [
		["down into a trench", "colonnade", Vector2(2000, 957), Vector2(2900, 1200)],
		["across a trench to the next shallow", "colonnade", Vector2(1900, 957), Vector2(3400, 960)],
		["out of a trench, back into the shallow", "colonnade", Vector2(2700, 1190), Vector2(1950, 960)],
		["the length of the colonnade", "colonnade", Vector2(3480, 957), Vector2(760, 960)],
		["under the hanging wall", "flooded_hall", Vector2(2800, 1055), Vector2(3420, 1160)],
		["back under it", "flooded_hall", Vector2(3200, 1055), Vector2(2560, 1160)],
		["under the well's dividing wall", "well", Vector2(1640, 815), Vector2(680, 900)],
		["and up the other side", "well", Vector2(900, 1900), Vector2(2200, 900)],
	]
	for step: Array in hunts:
		var time: int = await hunt(step[1], step[2], step[3])
		check("hunts the player %s" % step[0], time >= 0, "%d ticks, at %s" % [time, c.position])
	# A dry player on the move is shadowed, however long it takes
	await fresh("colonnade", SHALLOW, SHALLOW + Vector2(-300, 0))
	await until(ST.RECOVER)
	p.global_position = Vector2(2700, 780)
	p.velocity = Vector2.ZERO
	await ticks(900)
	check("never forgets", c._state == ST.CHASE and absf(c.position.x - 2700) < 80, str(c.position))
	check("and waits below, without attacking the platform", p.is_on_floor() and p.global_position.y == 780, str(p.global_position))
	# Out of the water, for instance over a ledge above another pool
	await fresh("cistern", Vector2(1760, 465), Vector2(400, 1380))
	c.global_position = Vector2(1100, 700)
	c._enter_state(ST.CHASE)
	await ticks(180)
	check("falls into water below and floats up", c._water != null and absf(c.position.y - 1437) < 1, str(c.position))
	await fresh("colonnade", SHALLOW, Vector2(620, 900))
	c.global_position = Vector2(200, 800)
	c._enter_state(ST.CHASE)
	await ticks(20)
	check("lands on dry ground", c.is_on_floor() and absf(c.position.y - 900) < 1, str(c.position))
	check("and still hunts there, slowly", await until(ST.STRIKE, 300) >= 0, str(c.position))
	var is_whole: bool = await until(ST.CHASE, 200) >= 0
	check("carrying on afterwards", is_whole, str(c.position))


func check_fighting() -> void:
	await fresh("colonnade", SHALLOW, Vector2(2140, 620))
	c.notice_range = Vector2.ZERO
	p.global_position = SHALLOW + Vector2(-60, 0)
	await ticks(30)
	check("harmless to touch while hidden", p.health.current == 100 and c._state == ST.PATROL, str(p.health.current))
	c._enter_state(ST.RECOVER)
	await ticks(3)
	check("but not once it has shown itself", p.health.current == 91, str(p.health.current))
	await fresh("colonnade", SHALLOW, Vector2(2140, 620))
	c.notice_range = Vector2.ZERO
	p.global_position = SHALLOW + Vector2(-190, 0)
	await ticks(2)
	await tap("light_attack")
	await ticks(20)
	check("a hit rouses it", c.health.current == 40 and c._state != ST.PATROL, "%d, %d" % [c.health.current, c._state])
	await fresh("colonnade", SHALLOW, Vector2(2140, 620))
	c._enter_state(ST.RECOVER)
	p.global_position = SHALLOW + Vector2(-190, 0)
	await tap("heavy_attack")
	await ticks(32)
	check("a heavy attack staggers it", c._state == ST.STAGGERED, "%d, %d" % [c.health.current, c._state])
	var died: Array[bool] = [false]
	c.died.connect(func() -> void: died[0] = true)
	var blow := AttackData.new()
	blow.damage = 999
	(c.get_node("Hurtbox") as Hurtbox).receive_hit(blow, 1.0)
	check("it can be defeated", died[0] and c._state == ST.DEAD, "ok")
	await ticks(75)
	check("remains are removed, leaving ankhs", not is_instance_valid(c), "ok")
