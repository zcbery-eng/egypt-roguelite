extends "res://tests/test_case.gd"
## The swarm's rush, what reaches it, and how to avoid it.

const ST := Enemy.State
const FLOOR_Y: float = 960.0

var p: Player
var s: ScarabSwarm


# Enemy test room with only a swarm, player parked at x
func fresh(x: float, swarm_x: float = 900.0, y: float = FLOOR_Y) -> void:
	release()
	change_scene_to_file("res://levels/test/enemy_test.tscn")
	await ticks(3)
	p = current_scene.get_node("Player")
	for enemy: Node in current_scene.get_node("Enemies").get_children():
		enemy.free()
	p.global_position = Vector2(x, FLOOR_Y)
	s = (load("res://enemies/scarab_swarm/scarab_swarm.tscn") as PackedScene).instantiate()
	s.position = Vector2(swarm_x, y)
	current_scene.get_node("Enemies").add_child(s)
	await ticks(2)


# A swarm that never notices or moves
func sleeping(x: float) -> void:
	await fresh(x)
	s.notice_range = Vector2.ZERO
	s.patrol_speed = 0.0
	s._enter_state(ST.PATROL)


func until(state: int, limit: int = 300) -> int:
	for i in limit:
		if s._state == state: return i
		await physics_frame
	return -1


# Downward attack from just above it
func stomp() -> void:
	p.global_position = Vector2(s.position.x, 870)
	p.velocity = Vector2.ZERO
	p.jump.clear_coyote()
	await physics_frame
	p.jump.clear_coyote()
	Input.action_press("move_down")
	await tap("light_attack")
	await ticks(14)
	Input.action_release("move_down")


func run() -> void:
	await fresh(100)
	var lo: float = INF
	var hi: float = -INF
	for i in 900:
		await physics_frame
		lo = minf(lo, s.position.x)
		hi = maxf(hi, s.position.x)
	check("patrols both ways around home", lo < 770 and lo > 750 and hi > 1030 and hi < 1050, "%.0f to %.0f" % [lo, hi])
	check("rests on the floor", absf(s.position.y - FLOOR_Y) < 1 and s.health.max_health == 20, str(s.position.y))

	# The rush
	await fresh(460)
	check("notices from farther away", await until(ST.ALERT, 5) >= 0, "ok")
	await until(ST.WINDUP)
	check("gathers at a distance", absf(s.position.x - p.position.x) > 200, "%.0f" % absf(s.position.x - p.position.x))
	var warning: int = await until(ST.STRIKE)
	check("warns for 0.45 s", absi(warning - 27) <= 2, "%d ticks" % warning)
	var from: float = s.position.x
	await until(ST.RECOVER)
	check("rush hurts a standing player once", p.health.current == 92, str(p.health.current))
	check("rush carries it past the player", from - s.position.x > 300 and s.position.x < p.position.x, "%.0f" % (from - s.position.x))
	var rest: int = await until(ST.CHASE)
	check("open for 0.9 s after", absi(rest - 54) <= 4, "%d ticks" % rest)

	# Avoiding it
	var jumps: Array[int] = []
	for k in range(0, 48, 4):
		await fresh(600)
		await until(ST.WINDUP)
		await ticks(k)
		Input.action_press("jump")
		await ticks(20)
		Input.action_release("jump")
		await until(ST.RECOVER)
		if p.health.current == 100: jumps.append(k)
	check("one jump clears it, with fair timing", jumps.size() >= 4, "press ticks after warning starts: %s" % [jumps])
	var dodges: Array[int] = []
	for k in range(20, 50, 2):
		await fresh(600)
		await until(ST.WINDUP)
		await ticks(k)
		Input.action_press("move_right")
		await tap("dodge")
		await until(ST.RECOVER)
		if p.health.current == 100: dodges.append(k)
	check("dodging through it works", dodges.size() >= 2, "press ticks after warning starts: %s" % [dodges])

	# What reaches it
	for index in 3:
		await sleeping(820)
		p.combat.weapon = p.combat.weapon.duplicate()
		p.combat.weapon.light_combo = [p.combat.weapon.light_combo[index]] as Array[AttackData]
		await tap("light_attack")
		await ticks(25)
		check("light swing %d hits from the side" % (index + 1), s.health.current == (10 if index < 2 else 4), str(s.health.current))
	await sleeping(820)
	for i in 50:
		if i % 4 == 0: Input.action_press("light_attack")
		else: Input.action_release("light_attack")
		await physics_frame
	release()
	check("a light combo defeats it without touching it", s._state == ST.DEAD and p.health.current == 100, "%d, %d" % [s.health.current, p.health.current])
	await sleeping(820)
	await tap("heavy_attack")
	await ticks(30)
	check("one heavy defeats it", s._state == ST.DEAD, str(s.health.current))
	await ticks(70)
	check("remains are removed", not is_instance_valid(s), "ok")
	# Downward attacks from a full jump, pressed at different moments
	var stomps: Array[int] = []
	for k in range(4, 48, 2):
		await sleeping(700)
		Input.action_press("jump")
		await ticks(3)
		# Under the player once they are in the air, since touching it hurts
		s.global_position.x = 700
		await ticks(k - 3)
		Input.action_press("move_down")
		await tap("light_attack")
		await ticks(50 - k)
		release()
		if s.health.current == 10: stomps.append(k)
	check("downward attack has a fair window in a jump", stomps.size() >= 4, "press ticks after jumping: %s" % [stomps])
	await sleeping(700)
	for hit in 2:
		await stomp()
		if hit == 0: check("downward attack scatters it", s.health.current == 10 and s._state == ST.STAGGERED, str(s.health.current))
		await ticks(20)
	check("two downward attacks defeat it", s._state == ST.DEAD, "ok")

	# Edges and walls
	await fresh(1250, 1500, 780)
	s._set_facing(-1.0)
	s._enter_state(ST.STRIKE)
	await ticks(90)
	check("rush stops at a ledge", s.position.y < 781 and s.position.x > 1300, str(s.position))
	await fresh(100, 1480, 780)
	s._set_facing(-1.0)
	s.velocity.x = -760.0
	s._enter_state(ST.RECOVER)
	s.position.x = 1400
	await ticks(50)
	check("does not slide off a ledge after a rush", s.position.y < 781, str(s.position))
	await fresh(1700, 1000)
	s._set_facing(1.0)
	s._enter_state(ST.STRIKE)
	await ticks(40)
	check("rush ends early at a wall", s._state != ST.STRIKE and s.position.x < 1300 and s.position.x > 1200, str(s.position))
