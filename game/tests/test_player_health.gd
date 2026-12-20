extends "res://tests/test_case.gd"
## Taking damage, protection, the trap and dying.

var p: Player
var trap: PulseTrap
var strike: AttackData


func reset(x: float, face: String = "move_right") -> void:
	release()
	await ticks(60)
	Input.action_press(face)
	await ticks(2)
	Input.action_release(face)
	p.health.restore()
	p.global_position = Vector2(x, 960)
	p.velocity = Vector2.ZERO
	await ticks(60)


func hit(dir: float) -> bool:
	return p.get_node("Hurtbox").receive_hit(strike, dir)


# Wait until n ticks before the next strike
func until_strike(n: int) -> void:
	while trap._phase != PulseTrap.Phase.ACTIVE: await physics_frame
	while trap._phase != PulseTrap.Phase.WARNING: await physics_frame
	# 36 warning ticks; one already started
	await ticks(36 - n)


func run() -> void:
	change_scene_to_file("res://levels/test/combat_test.tscn")
	await ticks(3)
	p = current_scene.get_node("Player")
	trap = current_scene.get_node("PulseTrap")
	strike = trap.attack
	# Single hit reaction
	await reset(300)
	check("hit lands", hit(1.0) and p.health.current == 80, str(p.health.current))
	await physics_frame
	await physics_frame
	var x_frozen: float = p.position.x
	await ticks(1)
	check("hit-stop freezes player", absf(p.position.x - x_frozen) < 0.01 and p.is_hurt(), str(p.position.x))
	Input.action_press("move_left")
	var hurt_ticks: int = 2
	while p.is_hurt() and hurt_ticks < 60:
		await physics_frame
		hurt_ticks += 1
	check("control returns after about 0.33 s", hurt_ticks >= 17 and hurt_ticks <= 23, str(hurt_ticks))
	check("knocked right against held left", p.position.x > 340, str(p.position.x))
	release()
	check("second hit ignored while protected", not hit(1.0) and p.health.current == 80, str(p.health.current))
	await ticks(60)
	check("hits land again after protection", hit(-1.0) and p.health.current == 60, str(p.health.current))
	var xl: float = p.position.x
	await ticks(20)
	check("left hit knocks left", p.position.x < xl - 30, "%.0f to %.0f" % [xl, p.position.x])
	# Interrupts
	await reset(600)
	await tap("heavy_attack")
	await ticks(5)
	hit(-1.0)
	await ticks(50)
	var dh: Health = current_scene.get_node("DummySingle/Health")
	check("hit interrupts attack", dh.current == 100 and not p.get_node("Combat").is_attacking(), str(dh.current))
	# Dodge protection window
	var safe: Array[int] = []
	for k in range(0, 17):
		await reset(300)
		Input.action_press("dodge")
		while not p.is_dodging(): await physics_frame
		await ticks(k)
		if not hit(1.0): safe.append(k)
	check("dodge protects early part only", safe.size() >= 10 and safe.size() <= 13 and safe[0] == 0 and not safe.has(14), str(safe))
	await reset(300)
	Input.action_press("dodge")
	while not p.is_dodging(): await physics_frame
	await ticks(13)
	hit(-1.0)
	await ticks(2)
	check("late hit interrupts dodge", p.is_hurt() and not p.is_dodging(), str(p.health.current))
	# Trap, for real
	await reset(1250)
	await until_strike(4)
	p.global_position = Vector2(1400, 960)
	await ticks(60)
	check("standing in trap costs 20 once", p.health.current == 80 and p.position.x < 1390, "%d at %.0f" % [p.health.current, p.position.x])
	await reset(1250)
	await until_strike(0)
	await ticks(30)
	check("outside trap is safe", p.health.current == 100, str(p.health.current))
	var dodged: Array[int] = []
	for n in range(-2, 18, 2):
		await reset(1290)
		await until_strike(n)
		Input.action_press("move_right")
		Input.action_press("dodge")
		await ticks(16)
		release()
		await ticks(25)
		if p.health.current == 100 and p.position.x > 1490: dodged.append(n)
	check("can dodge through the trap with timing", dodged.size() >= 2, "starts before strike that work: %s" % [dodged])
	var inside: Array[int] = []
	for n in range(0, 11, 2):
		await reset(1250)
		await until_strike(n + 3)
		p.global_position = Vector2(1400, 960)
		await ticks(3)
		await tap("dodge")
		await ticks(40)
		if p.health.current == 100: inside.append(n)
	check("dodging from inside the trap avoids the strike", inside.size() >= 4, str(inside))
	await reset(1250)
	await until_strike(12)
	Input.action_press("move_right")
	await ticks(30)
	check("walking through at the wrong time gets hit", p.health.current == 80, str(p.health.current))
	# Trap must not hurt dummies
	check("trap ignores dummies", (current_scene.get_node("DummyPairA/Health") as Health).current == 100, "ok")
	# Jump out of hurt: buffered presses work, no air jump from coyote
	await reset(300)
	hit(1.0)
	await ticks(8)
	await tap("jump")
	var fastest_rise: float = 0.0
	for i in 5:
		await physics_frame
		if p.is_hurt(): fastest_rise = minf(fastest_rise, p.velocity.y)
	check("cannot jump while hurt", fastest_rise > -300, str(fastest_rise))
	var heights: Array[float] = []
	for held: bool in [false, true]:
		await reset(300)
		hit(1.0)
		if held: Input.action_press("jump")
		var top: float = 960.0
		for i in 18:
			await physics_frame
			top = minf(top, p.position.y)
		heights.append(960.0 - top)
	check("holding jump does not change knockback", absf(heights[0] - heights[1]) < 0.1 and heights[0] > 4, str(heights))
	# Death
	await reset(300)
	for i in 5:
		hit(1.0)
		if i < 4: await ticks(75)
	await ticks(2)
	check("dies at zero health", p.is_dead() and p.health.current == 0, str(p.health.current))
	var label: Label = current_scene.get_node("MovementReadout/Label")
	await process_frame
	await process_frame
	check("readout shows death and health", label.text.contains("Dead") and label.text.contains("Health: 0 / 100"), label.text.replace("\n", " | "))
	await ticks(40)
	var dead_x: float = p.position.x
	Input.action_press("move_left")
	Input.action_press("jump")
	Input.action_press("light_attack")
	await ticks(10)
	check("no control while dead", absf(p.position.x - dead_x) < 1 and p.is_on_floor() and not p.is_attacking(), str(p.position))
	release()
	var old: Node = current_scene
	for i in 200:
		await physics_frame
		if current_scene != null and current_scene != old: break
	await ticks(5)
	var np: Player = current_scene.get_node("Player")
	check("room restarts with full health", np.health.current == 100 and not np.is_dead() and absf(np.position.x - 240) < 1, "%d %s" % [np.health.current, np.position])
