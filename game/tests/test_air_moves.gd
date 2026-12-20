extends "res://tests/test_case.gd"
## Air dash and downward attack.

var p: Player
var c: PlayerCombat
var dg: PlayerDodge
var hitd: AttackData


func fresh(scene: String, x: float, y: float, settle: int = 5) -> void:
	release()
	change_scene_to_file("res://levels/test/%s.tscn" % scene)
	await ticks(4)
	p = current_scene.get_node("Player")
	c = p.get_node("Combat")
	dg = p.get_node("Dodge")
	p.global_position = Vector2(x, y)
	p.velocity = Vector2.ZERO
	await ticks(settle)


# Presses dodge, then [ticks dashing, distance, vertical drift]
func dash() -> Array:
	await tap("dodge")
	var n: int = 0
	var from: Vector2 = p.position
	var to: Vector2 = from
	for i in 40:
		if p.is_air_dashing():
			n += 1
			to = p.position
		elif n > 0: break
		await physics_frame
	return [n, to.x - from.x, to.y - from.y]


func hp(n: String) -> int:
	return (current_scene.get_node(n + "/Health") as Health).current


func run() -> void:
	hitd = AttackData.new()
	hitd.damage = 5
	const M := "movement_test"
	await fresh(M, 240, 300)
	var r: Array = await dash()
	check("dash length and distance", absi(r[0] - 12) <= 1 and r[1] > 190 and r[1] < 235, str(r))
	check("dash is level", absf(r[2]) < 1, str(r[2]))
	check("run speed after dash", absf(p.velocity.x) <= p.max_speed + 1, str(p.velocity.x))
	await ticks(22)
	check("still airborne for second try", not p.is_on_floor(), str(p.position.y))
	r = await dash()
	check("only one dash per jump", r[0] == 0, str(r))
	await fresh(M, 240, 300)
	await dash()
	while not p.is_on_floor(): await physics_frame
	await ticks(25)
	await tap("jump")
	await ticks(8)
	r = await dash()
	check("landing restores it", r[0] > 8, str(r))
	await fresh(M, 400, 300)
	Input.action_press("move_left")
	r = await dash()
	check("dashes toward held direction", r[1] < -190, str(r))
	await fresh(M, 100, 300)
	Input.action_press("move_left")
	await physics_frame
	r = await dash()
	check("wall ends dash", p.position.x >= 59 and r[0] < 8, "%s %s" % [r, p.position])
	await fresh(M, 240, 300)
	dg.air_dash_enabled = false
	r = await dash()
	check("switch turns it off", r[0] == 0, str(r))
	await fresh(M, 240, 960, 20)
	dg.air_dash_enabled = false
	await tap("dodge")
	await ticks(2)
	check("ground dodge works without it", p.is_dodging() and p.is_invulnerable(), str(p.is_dodging()))
	# No protection on any tick
	var safe: Array[int] = []
	for k in 13:
		await fresh(M, 240, 300)
		await tap("dodge")
		while not p.is_air_dashing(): await physics_frame
		await ticks(k)
		var dashing: bool = p.is_air_dashing()
		if dashing and (p.is_invulnerable() or not p.get_node("Hurtbox").receive_hit(hitd, 1.0)): safe.append(k)
		elif dashing and k == 4:
			await ticks(2)
			check("hit interrupts dash", p.is_hurt() and not p.is_air_dashing(), str(p.health.current))
	check("air dash never protects", safe.is_empty(), str(safe))
	# Press just before landing becomes a protected ground dodge
	await fresh(M, 240, 600, 1)
	while p.position.y < 900: await physics_frame
	await tap("dodge")
	var kinds: Array[String] = []
	for i in 12:
		if p.is_air_dashing(): kinds.append("air")
		if p.is_dodging(): kinds.append("ground")
		await physics_frame
	check("press near ground waits for landing", kinds.has("ground") and not kinds.has("air"), str(kinds))
	# No boosted jump out of an air dash that lands
	await fresh(M, 240, 930, 0)
	dg.start(true)
	dg.finish()
	check("air dash gives no jump boost", not dg.has_jump_boost(), "")
	# Downward attack
	const C := "combat_test"
	await fresh(C, 700, 700, 1)
	Input.action_press("move_down")
	await tap("light_attack")
	await ticks(1)
	check("down + light in air is the down attack", c.is_down_attack(), c.get_animation())
	var top: int = hp("DummySingle")
	while p.is_attacking(): await physics_frame
	check("starting high misses", top == 100, str(top))
	await fresh(C, 700, 780, 1)
	Input.action_press("move_down")
	await tap("light_attack")
	var was_floor: bool = false
	for i in 30:
		if hp("DummySingle") < 100 and p.is_on_floor(): was_floor = true
		if hp("DummySingle") < 100: break
		await physics_frame
	check("hits an enemy below once for 10", hp("DummySingle") == 90 and not was_floor, "%d at %s" % [hp("DummySingle"), p.position])
	await ticks(40)
	check("no second hit from one swing", hp("DummySingle") == 90, str(hp("DummySingle")))
	await fresh(C, 300, 700, 1)
	Input.action_press("move_down")
	await tap("heavy_attack")
	await ticks(1)
	check("down + heavy stays a normal heavy", p.is_attacking() and not c.is_down_attack() and c.get_animation() == &"heavy", c.get_animation())
	await fresh(C, 300, 700, 1)
	await tap("light_attack")
	await ticks(1)
	check("light without down is unchanged", p.is_attacking() and not c.is_down_attack(), c.get_animation())
	await fresh(C, 300, 960, 20)
	Input.action_press("move_down")
	await tap("light_attack")
	await ticks(1)
	check("down + light on ground is a normal light", p.is_attacking() and not c.is_down_attack(), c.get_animation())
	await fresh(C, 300, 900, 1)
	Input.action_press("move_down")
	await tap("light_attack")
	while not p.is_on_floor(): await physics_frame
	await ticks(2)
	check("landing ends it", not p.is_attacking(), str(p.is_attacking()))
	var early: Array[int] = []
	var works: Array[int] = []
	for k in range(0, 17):
		await fresh(C, 300, 300, 1)
		Input.action_press("move_down")
		await tap("light_attack")
		while not p.is_attacking(): await physics_frame
		await ticks(k)
		var was_recovering: bool = c.get_phase() == PlayerCombat.Phase.RECOVERY
		await tap("dodge")
		for i in 9:
			if p.is_air_dashing():
				works.append(k)
				if not was_recovering: early.append(k)
				break
			await physics_frame
	check("recovery can be cancelled into a dash, the windup cannot", works.has(12) and works.has(14) and not works.has(0) and not works.has(2), "works %s, buffered %s" % [works, early])
	# Animation rows
	const R := PlayerVisual.SheetRow
	var v: PlayerVisual = p.get_node("Visual")
	for e: Array in [["dodge", R.AIR_DASH, 3], ["light_attack", R.DOWN_LIGHT, 5]]:
		await fresh(C, 300, 400, 1)
		v = p.get_node("Visual")
		if e[0] == "light_attack": Input.action_press("move_down")
		Input.action_press(e[0])
		var seen: Array[Vector2i] = []
		for i in 40:
			await process_frame
			if (p.is_air_dashing() or p.is_attacking()) and (seen.is_empty() or seen[-1] != v.frame_coords): seen.append(v.frame_coords)
		var want: Array[Vector2i] = []
		for i in e[2]: want.append(Vector2i(i, e[1]))
		check("%s animation plays through" % e[0], seen == want, str(seen))
	release()
