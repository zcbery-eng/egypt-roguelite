extends "res://tests/test_blessings.gd"
## Ra, Bastet, Thoth and Osiris, alone and together.


# A run with a warrior that survives everything, and the given weapon and blessings
func fight(weapon: String, gods: Array, gap: float = 100.0) -> void:
	await start()
	p.combat.equip(load("res://weapons/%s/%s.tres" % [weapon, weapon]))
	w.health.max_health = 5000
	w.health.restore()
	# It takes hits but never moves or fights back
	w.set_physics_process(false)
	for god: String in gods:
		grant(god)
	face(gap)
	await ticks(2)


func face(gap: float) -> void:
	place(w.global_position.x - gap)
	p._facing = 1.0


# Damage of each hit while pressing light over and over, the warrior held in place
func mash(count: int, gap: float, limit: int = 300) -> Array[int]:
	var hits: Array[int] = []
	var last: int = w.health.current
	for i in limit:
		w.global_position = Vector2(p.global_position.x + gap, 960)
		if i % 3 == 0: Input.action_press("light_attack")
		else: Input.action_release("light_attack")
		await physics_frame
		if w.health.current != last:
			hits.append(last - w.health.current)
			last = w.health.current
		if hits.size() == count: break
	release()
	return hits


func hit_once(action: String, gap: float) -> int:
	face(gap)
	await ticks(2)
	var before: int = w.health.current
	await tap(action)
	# Long enough that the next attack begins a new combo
	await ticks(60)
	return before - w.health.current


func blades() -> Array[Node]:
	return r.get_children().filter(func(node: Node) -> bool: return node is Projectile)


func run() -> void:
	enemy_hit = AttackData.new()
	enemy_hit.damage = 15
	await check_bastet()
	await check_thoth()
	await check_ra()
	await check_osiris()


func check_bastet() -> void:
	await fight("khopesh", ["bastet"])
	var hits: Array[int] = await mash(10, 100)
	check("nothing hurt the player meanwhile", p.health.current == 100, str(p.health.current))
	check("Bastet: every fifth hit is doubled", hits == [10, 10, 16, 10, 20, 16, 10, 10, 16, 20], str(hits))
	check("weapon data unchanged", p.combat.weapon.light_combo[0].damage == 10, "ok")
	await fight("khopesh", ["bastet"])
	await mash(4, 100)
	check("Bastet: the medallion lights up for the strong hit", blessings.effects[0].is_ready(), "ok")
	hit_player()
	check("Bastet: being hurt starts again", not blessings.effects[0].is_ready() and blessings.effects[0]._count == 0, "ok")
	await fight("khopesh", ["bastet", "sobek"])
	await mash(4, 100)
	hit_player()
	check("Bastet: a hit blocked by Sobek does not", blessings.effects[0].is_ready(), "ok")


func check_thoth() -> void:
	await fight("spear", ["thoth"])
	var far: int = await hit_once("light_attack", 170)
	var near: int = await hit_once("light_attack", 100)
	check("Thoth: a spear hits harder at its tip, not up close", far == 14 and near == 11, "%d far, %d near" % [far, near])
	for weapon: String in ["khopesh", "daggers"]:
		await fight(weapon, ["thoth"])
		var strong: Array[int] = []
		for gap in range(80, 200, 5):
			if await hit_once("light_attack", gap) > p.combat.weapon.light_combo[0].damage: strong.append(gap)
		check("Thoth: %s" % weapon, strong.is_empty() if weapon == "daggers" else strong.size() >= 2 and strong[0] >= 140, "stronger light attacks from %s" % [strong])


func check_ra() -> void:
	await fight("daggers", [])
	await mash(5, 60)
	var none: int = blades().size()
	await fight("daggers", ["ra"], 700)
	var seen: Array[int] = []
	var spawned: int = 0
	for i in 110:
		if i % 3 == 0: Input.action_press("light_attack")
		else: Input.action_release("light_attack")
		var before: int = blades().size()
		await physics_frame
		if blades().size() > before:
			spawned += 1
			seen.append(p.get_node("Visual").frame_coords.y)
	release()
	check("Ra: one blade, only from the last hit", none == 0 and spawned in [1, 2], "%d, %d" % [none, spawned])
	await ticks(40)
	check("Ra: blades fade away", blades().is_empty(), str(blades().size()))

	# Reach: the whole combo is thrown in place
	for gap: float in [350.0, 440.0, 620.0]:
		await fight("daggers", ["ra"], gap)
		await mash(1, gap, 75)
		await ticks(40)
		check("Ra: from %.0f away" % gap, 5000 - w.health.current == (10 if gap < 500 else 0), str(5000 - w.health.current))
	await fight("daggers", ["ra", "thoth"], 350)
	await mash(1, 350, 75)
	await ticks(40)
	check("Ra with Thoth: sunlight counts as a distant hit", 5000 - w.health.current == 13, str(5000 - w.health.current))
	await fight("khopesh", ["ra", "bastet"])
	var hits: Array[int] = await mash(5, 100)
	check("Ra with Bastet: sunlight counts toward the five", blessings.effects[1]._count in [0, 1] and hits.size() == 5, str(hits))

	# Not through walls, even when standing against one
	await fight("khopesh", ["ra"])
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	(shape.shape as RectangleShape2D).size = Vector2(20, 400)
	wall.add_child(shape)
	wall.position = Vector2(1300, 800)
	r.room.add_child(wall)
	for x: float in [1261.0, 1150.0]:
		place(x)
		p._facing = 1.0
		await ticks(3)
		for i in 75:
			w.global_position = Vector2(1400, 960)
			if i % 3 == 0: Input.action_press("light_attack")
			else: Input.action_release("light_attack")
			await physics_frame
		release()
		await ticks(30)
	check("Ra: stopped by walls", w.health.current == 5000, str(5000 - w.health.current))

	# Leaving the room while one is flying
	await fight("daggers", ["ra"], 700)
	for i in 110:
		if i % 3 == 0: Input.action_press("light_attack")
		else: Input.action_release("light_attack")
		await physics_frame
		if not blades().is_empty(): break
	release()
	r._open_room(1)
	await ticks(2)
	check("Ra: a flying blade does not follow into the next room", blades().is_empty(), "ok")


func check_osiris() -> void:
	await start("osiris")
	hit_player()
	check("Osiris: ordinary hits are not affected", p.health.current == 85 and blessings.effects[0].is_ready(), str(p.health.current))
	await ticks(60)
	enemy_hit.damage = 500
	hit_player()
	await ticks(2)
	check("Osiris: a killing blow leaves 30", p.health.current == 30 and not p.is_dead() and not (r.get_node("ResultLayer/ResultLabel") as Label).visible, str(p.health.current))
	check("Osiris: the medallion dims", not blessings.effects[0].is_ready(), "ok")
	await ticks(80)
	check("Osiris: a moment to get away", not hit_player() and p.health.current == 30, str(p.health.current))
	r._open_room(1)
	await ticks(60)
	hit_player()
	await ticks(2)
	check("Osiris: only once, even in another room", p.is_dead() and p.health.current == 0, str(p.health.current))
	await start("osiris")
	p.health.take_damage(95)
	p.hurtbox.grant_invulnerability(0.0)
	hit_player()
	check("Osiris: never below 30 when nearly dead", p.health.current == 30, str(p.health.current))
	enemy_hit.damage = 15
	await start()
	check("a new run starts without it", p.health.last_stand == 0, "ok")
