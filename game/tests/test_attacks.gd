extends "res://tests/test_case.gd"
## Attack timing, hits, interruptions and input, using training dummies.

var p: Player
var d: TrainingDummy


func hp(n: String) -> int:
	return (current_scene.get_node(n + "/Health") as Health).current


func reset(x: float, y: float = 960.0, face: String = "move_right") -> void:
	release()
	await ticks(2)
	while p.is_attacking() or p.is_dodging(): await physics_frame
	Input.action_press(face)
	await ticks(2)
	Input.action_release(face)
	p.global_position = Vector2(x, y)
	p.velocity = Vector2.ZERO
	await ticks(150) # also lets dummies reset


# Attacks and waits for it to end: ticks spent attacking
func swing(a: String) -> int:
	await tap(a)
	var n: int = 0
	var seen: bool = false
	for i in 100:
		if p.is_attacking():
			seen = true
			n += 1
		elif seen: break
		await physics_frame
	return n


# Earliest tick after start at which a dodge press interrupts, or -1
func cancel_at(a: String, k: int) -> bool:
	await reset(300)
	await tap(a)
	await ticks(k)
	Input.action_press("dodge")
	await physics_frame
	await physics_frame
	return p.is_dodging()


func run() -> void:
	change_scene_to_file("res://levels/test/combat_test.tscn")
	await ticks(5)
	p = current_scene.get_node("Player")
	d = current_scene.get_node("DummySingle")
	await reset(300)
	var lm: int = await swing("light_attack")
	await reset(300)
	var hm: int = await swing("heavy_attack")
	check("light lasts about 20 ticks", absi(lm - 20) <= 1, str(lm))
	check("heavy lasts about 46 ticks", absi(hm - 46) <= 1, str(hm))
	await reset(600)
	var lh: int = await swing("light_attack")
	check("light hits once for 10", hp("DummySingle") == 90, str(hp("DummySingle")))
	check("light hit-stop adds 3 ticks", lh - lm == 3, str(lh - lm))
	check("light pushes away", d.position.x > 705 and d.position.x < 740, str(d.position.x))
	await reset(600)
	check("dummy resets position and health", hp("DummySingle") == 100 and absf(d.position.x - 700) < 1, str(d.position))
	var hh: int = await swing("heavy_attack")
	check("heavy hits once for 25", hp("DummySingle") == 75, str(hp("DummySingle")))
	check("heavy hit-stop adds 6 ticks", hh - hm == 6, str(hh - hm))
	await ticks(20)
	check("heavy pushes farther", d.position.x > 760, str(d.position.x))
	# Light connects on the 6th tick or so; target freezes with the player
	await reset(600)
	await tap("light_attack")
	var hit_tick: int = -1
	var frozen: int = 0
	for i in 15:
		await physics_frame
		if hit_tick < 0 and hp("DummySingle") < 100: hit_tick = i
		elif hit_tick >= 0 and absf(d.position.x - 700) < 0.01: frozen += 1
	check("hit lands after windup", hit_tick >= 3 and hit_tick <= 6, str(hit_tick))
	check("dummy freezes during hit-stop", frozen >= 2 and frozen <= 4, str(frozen))
	await reset(600, 960, "move_left")
	await swing("light_attack")
	check("no hit behind", hp("DummySingle") == 100, str(hp("DummySingle")))
	await reset(800, 960, "move_left")
	await swing("light_attack")
	check("hits and pushes left", hp("DummySingle") == 90 and d.position.x < 695, str(d.position.x))
	await reset(1090)
	await swing("heavy_attack")
	check("one swing hits both dummies once", hp("DummyPairA") == 75 and hp("DummyPairB") == 75, "%d %d" % [hp("DummyPairA"), hp("DummyPairB")])
	# Turning mid swing
	await reset(600)
	await tap("heavy_attack")
	while not p.is_attacking(): await physics_frame
	Input.action_press("move_left")
	await ticks(30)
	check("cannot turn mid-swing", hp("DummySingle") == 75 and absf(p.position.x - 600) < 1, "%d %s" % [hp("DummySingle"), p.position.x])
	# Planted when attacking from a run
	await reset(200)
	Input.action_press("move_right")
	await ticks(20)
	await tap("heavy_attack")
	await ticks(8)
	check("running attack plants player", absf(p.velocity.x) < 1, str(p.velocity.x))
	# Dodge cancels
	var l_ok: Array[int] = []
	for k in range(0, 20):
		if await cancel_at("light_attack", k): l_ok.append(k)
	check("light: no cancel before hit window ends", not l_ok.is_empty() and l_ok[0] >= 7 and l_ok[0] <= 11, str(l_ok))
	var h_ok: Array[int] = []
	for k in range(14, 46):
		if await cancel_at("heavy_attack", k): h_ok.append(k)
	check("heavy: cancel only late in recovery", not h_ok.is_empty() and h_ok[0] >= 34 and h_ok[0] <= 39, str(h_ok))
	# Buffering and repeat
	await reset(300)
	Input.action_press("light_attack")
	var starts: int = 0
	var was: bool = false
	for i in 80:
		await physics_frame
		if p.is_attacking() and not was: starts += 1
		was = p.is_attacking()
	check("holding attack does not repeat", starts == 1, str(starts))
	await reset(600)
	await tap("light_attack")
	await ticks(19)
	await tap("light_attack")
	await ticks(30)
	check("press late in swing queues the next", hp("DummySingle") == 80, str(hp("DummySingle")))
	await reset(600)
	await tap("light_attack")
	await tap("heavy_attack")
	await ticks(70)
	check("press too early is dropped", hp("DummySingle") == 90, str(hp("DummySingle")))
	# Air
	await reset(1590)
	Input.action_press("jump")
	await ticks(15)
	await tap("light_attack")
	await physics_frame
	var airborne_attack: bool = p.is_attacking() and not p.is_on_floor()
	await ticks(30)
	check("jumping attack hits raised dummy", airborne_attack and hp("DummyRaised") < 100, "%s %d" % [airborne_attack, hp("DummyRaised")])
	await reset(300)
	Input.action_press("jump")
	await tap("light_attack")
	await ticks(6)
	check("jump and attack together", p.position.y < 955 and p.is_attacking(), str(p.position.y))
	# Attack straight out of a dodge
	await reset(300)
	await tap("dodge")
	await ticks(12)
	await tap("light_attack")
	await ticks(5)
	check("attack buffered out of dodge", p.is_attacking(), str(p.is_attacking()))
	# Depletion: 4 heavies, then no more hits until reset. Remove the pair so
	# the dummy cannot be knocked into them.
	current_scene.get_node("DummyPairA").queue_free()
	current_scene.get_node("DummyPairB").queue_free()
	await reset(600)
	for i in 4:
		p.global_position.x = d.global_position.x - 100
		await swing("heavy_attack")
	check("dummy health runs out", hp("DummySingle") == 0, str(hp("DummySingle")))
	p.global_position.x = d.global_position.x - 100
	var x0: float = d.position.x
	var extra: int = await swing("light_attack")
	check("no hits on defeated dummy", extra == lm and absf(d.position.x - x0) < 1, "%d" % extra)
	await ticks(140)
	check("defeated dummy recovers", hp("DummySingle") == 100, str(hp("DummySingle")))
	var res: WeaponData = load("res://weapons/khopesh/khopesh.tres")
	check("weapon data unchanged", res.light_combo[0].damage == 10 and res.heavy_attack.damage == 25, res.display_name)
	# Real device events
	for c: Array in [[KEY_J, 0, 0, 90], [KEY_K, 0, 0, 75], [0, MOUSE_BUTTON_LEFT, 0, 90], [0, MOUSE_BUTTON_RIGHT, 0, 75], [0, 0, JOY_BUTTON_X, 90], [0, 0, JOY_BUTTON_Y, 75]]:
		await reset(600)
		for pressed: bool in [true, false]:
			var e: InputEvent
			if c[0]:
				e = InputEventKey.new()
				e.physical_keycode = c[0]
			elif c[1]:
				e = InputEventMouseButton.new()
				e.button_index = c[1]
			else:
				e = InputEventJoypadButton.new()
				e.button_index = c[2]
			e.pressed = pressed
			Input.parse_input_event(e)
			await ticks(2)
		await ticks(40)
		check("input %s" % [c.slice(0, 3)], hp("DummySingle") == c[3], str(hp("DummySingle")))
