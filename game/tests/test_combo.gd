extends "res://tests/test_case.gd"
## Light combo order, follow-ups and what restarts it.

var p: Player
var d: TrainingDummy
var h: Health
var hits: Array[int] = []
var last: int = 100


func tick() -> void:
	await physics_frame
	if h.current < last: hits.append(last - h.current)
	last = h.current


func ticks(n: int) -> void:
	for i in n: await tick()


func tap(a: String) -> void:
	Input.action_press(a)
	await tick()
	Input.action_release(a)


func reset(x: float, y: float = 960.0, face: String = "move_right") -> void:
	release()
	await ticks(2)
	while p.is_attacking() or p.is_dodging(): await tick()
	Input.action_press(face)
	await ticks(2)
	Input.action_release(face)
	p.global_position = Vector2(x, y)
	p.velocity = Vector2.ZERO
	await ticks(150)
	hits.clear()
	last = h.current


func wait_hits(n: int) -> void:
	for i in 60:
		if hits.size() >= n: return
		await tick()


func run() -> void:
	change_scene_to_file("res://levels/test/combat_test.tscn")
	await physics_frame
	await physics_frame
	p = current_scene.get_node("Player")
	d = current_scene.get_node("DummySingle")
	h = d.get_node("Health")
	# Mashing gives the full combo, then restarts it
	await reset(600)
	for i in 100:
		if i % 4 == 0: Input.action_press("light_attack")
		else: Input.action_release("light_attack")
		await tick()
		if hits.size() == 3: break
	check("mashing lands 10, 10, 16", hits == [10, 10, 16], str(hits))
	# Pressing once on each hit, from point blank to max reach
	for dist: int in [40, 100, 150]:
		await reset(700 - dist)
		await tap("light_attack")
		await wait_hits(1)
		await tap("light_attack")
		await wait_hits(2)
		await tap("light_attack")
		await ticks(40)
		check("press on each hit, from %d px" % dist, hits == [10, 10, 16], "%s moved %.0f" % [hits, p.position.x - 700 + dist])
	await reset(780, 960, "move_left")
	await tap("light_attack")
	await wait_hits(1)
	await tap("light_attack")
	await wait_hits(2)
	await tap("light_attack")
	await ticks(40)
	check("combo works leftwards", hits == [10, 10, 16], str(hits))
	# One press is one attack
	await reset(600)
	await tap("light_attack")
	await ticks(60)
	check("single press, single hit", hits == [10], str(hits))
	# Follow-up after the swing ends: continue within the window, restart after it
	for c: Array in [[5, "second step"], [30, "first step"]]:
		await reset(300)
		await tap("light_attack")
		await ticks(2)
		while p.is_attacking(): await tick()
		await ticks(c[0])
		var x: float = p.position.x
		await tap("light_attack")
		await ticks(12)
		var stepped: bool = p.position.x - x > 10
		check("%d ticks after swing gives %s" % c, stepped == (c[0] == 5), "moved %.0f" % (p.position.x - x))
	# Finisher has no early follow-up: fourth press does not cut its recovery
	await reset(600)
	await tap("light_attack")
	await wait_hits(1)
	await tap("light_attack")
	await wait_hits(2)
	await tap("light_attack")
	await wait_hits(3)
	var n: int = 0
	while p.is_attacking() and n < 60:
		await tick()
		n += 1
	check("finisher recovery plays out", n >= 24, "%d ticks" % n)
	# Heavy chains from a light, and resets the combo
	await reset(600)
	await tap("light_attack")
	await wait_hits(1)
	await tap("heavy_attack")
	await ticks(45)
	check("light into heavy", hits == [10, 25], str(hits))
	# Turning between hits
	await reset(800, 960, "move_left")
	await tap("light_attack")
	await wait_hits(1)
	Input.action_press("move_right")
	await tap("light_attack")
	await ticks(25)
	Input.action_release("move_right")
	check("can turn between hits", hits == [10] and p.position.x > 805, "%s x=%.0f" % [hits, p.position.x])
	# Dodge ends the combo
	await reset(300)
	await tap("light_attack")
	await ticks(11)
	await tap("dodge")
	await ticks(3)
	var dodged: bool = p.is_dodging()
	while p.is_dodging(): await tick()
	await ticks(6)
	var x1: float = p.position.x
	await tap("light_attack")
	await ticks(12)
	check("dodge resets combo", dodged and p.position.x - x1 < 5, "%s moved %.0f" % [dodged, p.position.x - x1])
	# Airborne combo does not step or stall
	await reset(300)
	Input.action_press("jump")
	await ticks(4)
	await tap("light_attack")
	await ticks(13)
	await tap("light_attack")
	await ticks(6)
	check("air combo stays put horizontally", p.is_attacking() and absf(p.position.x - 300) < 1, str(p.position))
	await reset(600)
	await tap("light_attack")
	await ticks(150)
	check("khopesh has three lights", p.get_node("Combat").weapon.light_combo.size() == 3, "ok")
