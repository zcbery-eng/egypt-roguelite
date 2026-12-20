extends "res://tests/test_case.gd"
## Touching enemies hurts for half of their attack damage.

const ST := Enemy.State

var p: Player
var e: Enemy


# An enemy that never notices or moves, and the player far away
func fresh(kind: String) -> void:
	release()
	change_scene_to_file("res://levels/test/enemy_test.tscn")
	await ticks(3)
	p = current_scene.get_node("Player")
	for enemy: Node in current_scene.get_node("Enemies").get_children():
		enemy.free()
	e = (load("res://enemies/%s/%s.tscn" % [kind, kind]) as PackedScene).instantiate()
	e.position = Vector2(900, 960)
	e.notice_range = Vector2.ZERO
	e.patrol_speed = 0.0
	current_scene.get_node("Enemies").add_child(e)
	await ticks(2)


func place(x: float, y: float = 960.0) -> void:
	p.global_position = Vector2(x, y)
	p.velocity = Vector2.ZERO


func run() -> void:
	for kind: String in ["undead_warrior", "scarab_swarm"]:
		var expected: int = 8 if kind == "undead_warrior" else 4
		await fresh(kind)
		place(900 - 90)
		await ticks(10)
		check("%s: standing close is safe" % kind, p.health.current == 100, str(p.health.current))
		place(900 - 20)
		await ticks(3)
		check("%s: touching costs half an attack" % kind, p.health.current == 100 - expected and p.is_hurt(), str(p.health.current))
		check("%s: pushes the player away" % kind, p.velocity.x < 0.0 or p.global_position.x < 880, str(p.velocity))
		await ticks(25)
		place(900 + 20)
		await ticks(5)
		check("%s: protected for a moment afterwards" % kind, p.health.current == 100 - expected, str(p.health.current))
		for i in 60:
			place(920)
			await physics_frame
		check("%s: staying in contact hurts again" % kind, p.health.current == 100 - 2 * expected, str(p.health.current))
		await fresh(kind)
		e._enter_state(ST.STAGGERED)
		place(900)
		await ticks(10)
		check("%s: safe while staggered" % kind, p.health.current == 100, str(p.health.current))
		await fresh(kind)
		e.health.take_damage(999)
		e._enter_state(ST.DEAD)
		place(900)
		await ticks(30)
		check("%s: safe once defeated" % kind, p.health.current == 100, str(p.health.current))
		await fresh(kind)
		place(900)
		e._enter_state(ST.STRIKE)
		e._hitbox.position.x = 0.0
		await ticks(3)
		check("%s: attack counts in full, only once" % kind, p.health.current == 100 - e.attack.damage, str(p.health.current))

	check("shared attack data unchanged", (load("res://enemies/undead_warrior/undead_warrior_swing.tres") as AttackData).damage == 15)
	# The whole combo from any usual distance, standing or running in
	for kind: String in ["undead_warrior", "scarab_swarm"]:
		var lost: int = 0
		var landed: int = 0
		for gap in range(80, 260, 20):
			await fresh(kind)
			e.alert_time = 99.0
			e.health.max_health = 500
			e.health.restore()
			place(900 - gap)
			await ticks(2)
			Input.action_press("move_right")
			if gap > 140: await ticks((gap - 120) / 8)
			for i in 75:
				if i % 4 == 0: Input.action_press("light_attack")
				else: Input.action_release("light_attack")
				await physics_frame
				if e._state == ST.STAGGERED: break
			release()
			lost += 100 - p.health.current
			if e._state == ST.STAGGERED: landed += 1
		check("%s: a combo never steps into it" % kind, lost == 0 and landed >= 8, "lost %d, %d of 9 finishers landed" % [lost, landed])

	# A dodge passes through, an air dash does not
	await fresh("undead_warrior")
	place(770)
	await ticks(2)
	Input.action_press("move_right")
	await tap("dodge")
	Input.action_release("move_right")
	await ticks(30)
	check("ground dodge passes through safely", p.health.current == 100 and p.global_position.x > 960, "%d at %.0f" % [p.health.current, p.global_position.x])
	await fresh("undead_warrior")
	place(770, 900)
	await ticks(1)
	await tap("dodge")
	await ticks(14)
	check("air dash into an enemy hurts", p.health.current == 92, str(p.health.current))
	await fresh("scarab_swarm")
	place(900, 870)
	p.jump.clear_coyote()
	await ticks(1)
	p.jump.clear_coyote()
	Input.action_press("move_down")
	await tap("light_attack")
	await ticks(20)
	release()
	check("landing on a swarm just hit is safe", e.health.current == 10 and p.is_on_floor() and p.health.current == 100, "%d, %d" % [e.health.current, p.health.current])
