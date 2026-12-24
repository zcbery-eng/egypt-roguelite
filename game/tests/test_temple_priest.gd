extends "res://tests/test_case.gd"
## The priest's bolts, how it keeps away, and how to beat it.

const ST := Enemy.State
const FLOOR_Y: float = 960.0

var p: Player
var e: TemplePriest


# Enemy test room with only a priest
func fresh(player_x: float, priest_x: float = 1000.0) -> void:
	release()
	change_scene_to_file("res://levels/test/enemy_test.tscn")
	await ticks(3)
	p = current_scene.get_node("Player")
	for enemy: Node in current_scene.get_node("Enemies").get_children():
		enemy.free()
	p.global_position = Vector2(player_x, FLOOR_Y)
	e = (load("res://enemies/temple_priest/temple_priest.tscn") as PackedScene).instantiate()
	e.position = Vector2(priest_x, FLOOR_Y)
	current_scene.get_node("Enemies").add_child(e)
	await ticks(2)


func until(state: int, limit: int = 300) -> int:
	for i in limit:
		if e._state == state: return i
		await physics_frame
	return -1


func bolts() -> Array:
	return current_scene.get_node("Enemies").get_children().filter(func(n: Node) -> bool: return n is Projectile and not n.is_queued_for_deletion())


# Until the bolt in the air is gone
func until_gone() -> void:
	await ticks(3)
	for i in 300:
		if bolts().is_empty(): return
		await physics_frame


func run() -> void:
	await check_casting()
	await check_avoiding()
	await check_distance()
	await check_fighting()
	await check_aim()


func check_casting() -> void:
	await fresh(500)
	check("notices from far away", await until(ST.ALERT, 5) >= 0, "ok")
	await until(ST.WINDUP)
	var warning: int = await until(ST.STRIKE)
	check("warns for 0.7 s", absi(warning - 42) <= 2, "%d ticks" % warning)
	await ticks(2)
	check("throws one bolt", bolts().size() == 1, str(bolts().size()))
	var bolt: Projectile = bolts()[0]
	var from: Vector2 = bolt.global_position
	await ticks(30)
	check("the bolt is slower than a running player", bolt.global_position.distance_to(from) / 0.5 < 450, "%.0f px/s" % (bolt.global_position.distance_to(from) / 0.5))
	await until_gone()
	check("it hurts a player who stands still, once", p.health.current == 88, str(p.health.current))
	await until(ST.WINDUP)
	check("then it casts again", e._state == ST.WINDUP and p.health.current == 88, str(p.health.current))


func check_avoiding() -> void:
	var jumps: Array[int] = []
	var dodges: Array[int] = []
	for k in range(0, 90, 10):
		for way: String in ["jump", "dodge"]:
			await fresh(500)
			await until(ST.STRIKE)
			await ticks(k)
			if way == "jump":
				Input.action_press("move_right")
				Input.action_press("jump")
				await ticks(24)
			else:
				Input.action_press("move_right")
				await tap("dodge")
			release()
			await until_gone()
			if p.health.current == 100: (jumps if way == "jump" else dodges).append(k)
	check("jumping toward it avoids a bolt, with fair timing", jumps.size() >= 3, "ticks after the throw: %s" % [jumps])
	check("so does dodging", dodges.size() >= 3, "ticks after the throw: %s" % [dodges])


func check_distance() -> void:
	await fresh(840)
	e._enter_state(ST.CHASE)
	e._pause_timer = 5.0
	var from: float = e.position.x
	await ticks(60)
	check("backs away from a player who is close, still facing them", e.position.x - from > 90 and e._facing < 0.0, "%.0f" % (e.position.x - from))
	check("slower than the player runs", e.retreat_speed < p.max_speed / 3.0, str(e.retreat_speed))
	e._pause_timer = 60.0
	await ticks(400)
	check("until a wall stops it", absf(e.velocity.x) < 1 and e.position.x < 1300, str(e.position))
	# On a platform it stays put
	await fresh(1250)
	e.global_position = Vector2(1500, 780)
	p.global_position = Vector2(1420, 780)
	e._enter_state(ST.CHASE)
	e._pause_timer = 60.0
	await ticks(300)
	check("never backs off a ledge", absf(e.position.y - 780) < 1, str(e.position))
	await fresh(500)
	await until(ST.CHASE)
	p.global_position.x = -2000
	await ticks(5)
	check("gives up on a player who gets away", e._state == ST.PATROL, str(e._state))


func check_fighting() -> void:
	await fresh(500)
	await until(ST.WINDUP)
	p.global_position = Vector2(880, FLOOR_Y)
	await ticks(1)
	await tap("light_attack")
	await ticks(16)
	check("a light hit interrupts its spell", e._state == ST.STAGGERED and e.health.current == 20 and bolts().is_empty(), "%d, %d" % [e._state, e.health.current])
	for i in 60:
		if i % 4 == 0: Input.action_press("light_attack")
		else: Input.action_release("light_attack")
		if i % 12 == 0: p.global_position.x = e.global_position.x - 110
		await physics_frame
	release()
	check("a light combo defeats it", e._state == ST.DEAD, str(e.health.current))
	check("without it landing anything", p.health.current == 100, str(p.health.current))
	await ticks(75)
	check("remains are removed", not is_instance_valid(e), "ok")


func check_aim() -> void:
	# From above and from below, and through one-way platforms but not walls
	await fresh(500)
	e.set_physics_process(false)
	e._set_facing(-1.0)
	p.global_position = Vector2(700, 700)
	var down: Vector2 = e._get_aim(Vector2(1000, 300))
	var up: Vector2 = e._get_aim(Vector2(1000, 900))
	check("aims down and up", down.y > 0.5 and up.y < -0.4 and down.x < 0.0 and up.x < 0.0, "%s %s" % [down, up])
	p.global_position = Vector2(1200, 960)
	check("never turns to throw behind", e._get_aim(Vector2(900, 800)).x < 0.0, str(e._get_aim(Vector2(900, 800))))
	# In the temple: from its lookout down into the shallows
	var rooms: Array[String] = ["temple/colonnade"]
	var r: Run = open_run(0, 0, rooms)
	await ticks(3)
	p = r.get_node("Player")
	for enemy: Node in r.room.get_node("Enemies").get_children():
		if enemy is TemplePriest: e = enemy
		else: enemy.free()
	p.global_position = Vector2(1920, 960)
	var is_hit: bool = false
	for i in 300:
		await physics_frame
		is_hit = is_hit or p.health.current < 100
	check("a priest on the lookout reaches the shallows", is_hit, str(p.health.current))
	# A wall between them
	var bolt := (load("res://enemies/temple_priest/water_bolt.tscn") as PackedScene).instantiate() as Projectile
	bolt.heading = Vector2.DOWN
	bolt.position = Vector2(2300, 800)
	r.room.add_child(bolt)
	await ticks(60)
	check("bolts burst on stone", not is_instance_valid(bolt), "ok")
	# None may follow into the next room
	var pair: Array[String] = ["temple/colonnade", "temple/well"]
	r = open_run(0, 0, pair)
	await ticks(3)
	e = r.room.get_node("Enemies/PriestLookout")
	r._player.global_position = Vector2(1920, 960)
	await until(ST.RECOVER)
	r._change_room(1)
	await ticks(60)
	var left: int = r.find_children("*", "Projectile", true, false).size()
	check("bolts stay in their room", left == 0 and r.get_room_index() == 1, str(left))
