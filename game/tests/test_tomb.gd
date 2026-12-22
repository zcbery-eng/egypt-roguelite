extends "res://tests/route_test_case.gd"
## The tomb room: routes, walls, enemies and traps.

const ST := Enemy.State


func n(path: String) -> Node:
	var run_scene := current_scene as Run
	return run_scene.get_node(path) if run_scene.has_node(path) else run_scene.room.get_node(path)


func fresh(empty: bool) -> void:
	open_run(1)
	await ticks(3)
	p = n("Player")
	if empty:
		for c: Node in n("Enemies").get_children(): c.queue_free()
		n("TrapFirst").queue_free()
		n("TrapSecond").queue_free()
	await ticks(2)


func light() -> AttackData:
	return load("res://weapons/khopesh/khopesh.tres").heavy_attack


# Every route must work for a new player, who has no air dash.
func _init() -> void:
	has_unlocks = false


func run() -> void:
	var up: Array = [[3180, 3360, 800], [3440, 3584, 640], [3500, 3360, 480], [3275, 3120, 400], [2360, 2200, 220], [1830], [1800, 1650, 240], [1560, 1448, 60], [1000]]
	await fresh(true)
	var msg: String = await route([[850, 1000, 832], [1300]] + up)
	check("main route passable with normal jumps", msg == "", "%s%s" % [msg, p.position])
	Input.action_press("move_left")
	for i in 200:
		await physics_frame
		if (current_scene as Run).get_room_index() == 2: break
	release()
	check("exit leads to the next room", (current_scene as Run).get_room_index() == 2, "ok")
	await fresh(true)
	msg = await route([[850, 1000, 832], [1700], [1760, 1930, 800], [2020, 2200, 640], [2310, 2500, 640], [2800]])
	check("platform route over the traps works", msg == "", msg)
	# Enemies stay put and calm while the player waits at the entrance
	await fresh(false)
	var homes: Dictionary = {}
	for w: Enemy in n("Enemies").get_children(): homes[w] = w.position
	var worst: float = 0.0
	var calm: bool = true
	for i in 900:
		await physics_frame
		for w: Enemy in homes:
			worst = maxf(worst, absf(w.position.y - homes[w].y))
			if w._state != ST.PATROL: calm = false
	check("six enemies patrol without falling", homes.size() == 6 and worst < 2 and calm, "%d, y drift %.1f" % [homes.size(), worst])
	check("entrance is safe", p.health.current == 100, "ok")
	# Sight blocked by dividing wall, then clear on its side
	var b: Enemy = n("Enemies/WarriorBehindWall")
	b.global_position.x = 1330
	b._home_x = 1330
	p.global_position = Vector2(1560, 400)
	p.velocity = Vector2.ZERO
	await ticks(90)
	check("warrior cannot see through wall", b._state == ST.PATROL, ST.keys()[b._state])
	# Attacks blocked through the wall, both ways
	b.patrol_speed = 0.0
	b.global_position = Vector2(1365, 400)
	p.global_position = Vector2(1526, 400)
	var gap_hits: bool = false
	Input.action_press("move_left")
	await ticks(2)
	Input.action_release("move_left")
	p.global_position = Vector2(1526, 400)
	b.global_position = Vector2(1368, 400)
	Input.action_press("heavy_attack")
	await ticks(30)
	Input.action_release("heavy_attack")
	gap_hits = b.health.current < 60
	check("heavy cannot hit through wall", not gap_hits and absf(p.position.x - b.position.x) < 170, "gap %.0f hp %d" % [absf(p.position.x - b.position.x), b.health.current])
	# Control: same swing, same distance, no wall
	await ticks(60)
	p.global_position = Vector2(1158, 400)
	b.global_position = Vector2(1000, 400)
	Input.action_press("heavy_attack")
	for i in 30:
		await physics_frame
		if b.health.current < 60: break
	Input.action_release("heavy_attack")
	check("same heavy at same distance hits in the open", b.health.current == 35, str(b.health.current))
	while p.is_attacking() or b._state == ST.STAGGERED: await physics_frame
	b._enter_state(ST.PATROL)
	p.health.restore()
	var hb: Hitbox = b.get_node("Hitbox")
	p.global_position = Vector2(1526, 400)
	b.global_position = Vector2(1368, 400)
	await ticks(1)
	var wide: AttackData = light().duplicate()
	wide.hitbox_size = Vector2(400, 130)
	hb.begin_swing(wide, 1.0)
	check("warrior cannot hit through wall", not hb.strike() and p.health.current == 100, str(p.health.current))
	p.global_position = Vector2(1290, 400)
	await ticks(2)
	hb.begin_swing(wide, 1.0)
	check("same swing hits without a wall", hb.strike() and p.health.current == 75, str(p.health.current))
	await fresh(false)
	b = n("Enemies/WarriorBehindWall")
	p.global_position = Vector2(b.position.x + 300, 400)
	await ticks(5)
	check("warrior sees player on its side", b._state == ST.ALERT, ST.keys()[b._state])
	# Traps offset
	await fresh(false)
	var first: int = -1
	var second: int = -1
	for i in 200:
		await physics_frame
		if first < 0 and n("TrapFirst")._phase == PulseTrap.Phase.ACTIVE: first = i
		if second < 0 and n("TrapSecond")._phase == PulseTrap.Phase.ACTIVE: second = i
	check("traps strike at different times", second - first > 30, "%d and %d" % [first, second])
	# HUD, defeat count and death
	var bar: HealthBar = n("PlayerHud/HealthBar")
	p.get_node("Hurtbox").receive_hit(n("TrapFirst").attack, 1.0)
	check("health bar follows damage", bar.get_fill_width() == 96 and bar.size.x == 120, str(bar.get_fill_width()))
