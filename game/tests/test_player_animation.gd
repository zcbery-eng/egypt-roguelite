extends "res://tests/test_case.gd"
## Player frames match movement, attacks and hits.

const R := PlayerVisual.SheetRow
var p: Player
var v: PlayerVisual
var c: PlayerCombat


func fresh(x: float) -> void:
	release()
	change_scene_to_file("res://levels/test/combat_test.tscn")
	for i in 3: await physics_frame
	p = current_scene.get_node("Player")
	v = p.get_node("Visual")
	c = p.get_node("Combat")
	p.global_position.x = x
	for i in 10: await physics_frame


# Frames seen while a condition holds, in order
func watch(while_true: Callable, limit: int = 120) -> Array[Vector2i]:
	var seen: Array[Vector2i] = []
	for i in limit:
		await process_frame
		if not while_true.call():
			if not seen.is_empty(): break
		elif seen.is_empty() or seen[-1] != v.frame_coords: seen.append(v.frame_coords)
	return seen


func row(r: int, n: int) -> Array[Vector2i]:
	var a: Array[Vector2i] = []
	for i in n: a.append(Vector2i(i, r))
	return a


func run() -> void:
	await fresh(300)
	var s: Array[Vector2i] = await watch(func() -> bool: return true, 60)
	check("idle loops", s.slice(0, 5).all(func(f: Vector2i) -> bool: return f.y == R.IDLE) and s.size() >= 5, str(s.size()))
	Input.action_press("move_left")
	for i in 4: await physics_frame
	check("faces left at once", v.flip_h, str(v.flip_h))
	release()
	await fresh(100)
	Input.action_press("move_right")
	for i in 12: await physics_frame
	var from: float = p.global_position.x
	s = await watch(func() -> bool: return p.global_position.x < 600)
	var d: float = p.global_position.x - from
	check("run frames follow distance", s.all(func(f: Vector2i) -> bool: return f.y == R.RUN) and absf(d / 24.0 - s.size()) < 2.5, "%.0f px, %d frames" % [d, s.size()])
	await fresh(300)
	Input.action_press("jump")
	s = await watch(func() -> bool: return not p.is_on_floor())
	check("jump: rise, peak, fall", s == row(R.AIR, 3), str(s))
	await fresh(300)
	Input.action_press("dodge")
	s = await watch(func() -> bool: return p.is_dodging())
	check("dodge plays through", s == row(R.DODGE, 4), str(s))
	for entry: Array in [["light_attack", R.LIGHT_1, 5], ["heavy_attack", R.HEAVY, 8]]:
		await fresh(300)
		Input.action_press(entry[0])
		s = await watch(func() -> bool: return p.is_attacking())
		check("%s plays every frame" % entry[0], s == row(entry[1], entry[2]), str(s.size()))
	# Active frames line up exactly with the damage window, for all four attacks
	await fresh(300)
	var rows_seen: Array[int] = []
	var wrong: String = ""
	var starts: Dictionary = {R.LIGHT_1: 1, R.LIGHT_2: 1, R.LIGHT_3: 2, R.HEAVY: 3}
	for i in 130:
		if i % 5 == 0: Input.action_press("heavy_attack" if rows_seen.has(R.LIGHT_3) else "light_attack")
		await physics_frame
		await process_frame
		release()
		if not p.is_attacking(): continue
		var f: Vector2i = v.frame_coords
		if not rows_seen.has(f.y): rows_seen.append(f.y)
		var shows_slash: bool = f.x >= starts.get(f.y, 99) and f.x < starts.get(f.y, 99) + 2
		if shows_slash != (c.get_phase() == PlayerCombat.Phase.ACTIVE): wrong = str(f)
	check("combo order", rows_seen.slice(0, 4) == [R.LIGHT_1, R.LIGHT_2, R.LIGHT_3, R.HEAVY], str(rows_seen))
	check("slash shows exactly while the attack can hit", wrong == "", wrong)
	await fresh(300)
	Input.action_press("jump")
	for i in 8: await physics_frame
	Input.action_press("light_attack")
	s = await watch(func() -> bool: return p.is_attacking() and not p.is_on_floor())
	check("air attack uses air frames", s == row(R.AIR_LIGHT_1, 5), str(s))
	# Hits
	await fresh(300)
	var hit := AttackData.new()
	hit.damage = 10
	hit.hit_stop = 0.05
	p.get_node("Hurtbox").receive_hit(hit, 1.0)
	await physics_frame
	await process_frame
	check("hurt frame and flash", v.frame_coords.y == R.HURT and v.material.get_shader_parameter("is_flashing"), str(v.frame_coords))
	s = await watch(func() -> bool: return p.is_hurt())
	check("hurt plays through", s == row(R.HURT, 2), str(s))
	check("faded while protected", p.is_invulnerable() and v.self_modulate.a == 0.5 and not v.material.get_shader_parameter("is_flashing"), str(v.self_modulate.a))
	for i in 60: await physics_frame
	check("solid again afterwards", v.self_modulate.a == 1.0, str(v.self_modulate.a))
	hit.damage = 999
	p.get_node("Hurtbox").receive_hit(hit, 1.0)
	s = await watch(func() -> bool: return is_instance_valid(p) and p.is_dead(), 145)
	check("death plays and holds", s == row(R.DEATH, 8), str(s))
	release()
