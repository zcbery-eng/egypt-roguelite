extends "res://tests/test_case.gd"
## How the daggers behave.

const ST := Enemy.State
const DAGGERS: String = "res://weapons/daggers/daggers.tres"

var p: Player
var e: Enemy


# An enemy that never acts, and the player to its left, holding the daggers
func fight(kind: String, gap: float, health: int = 500) -> void:
	release()
	change_scene_to_file("res://levels/test/enemy_test.tscn")
	await ticks(3)
	p = current_scene.get_node("Player")
	p.combat.equip(load(DAGGERS))
	for enemy: Node in current_scene.get_node("Enemies").get_children():
		enemy.free()
	e = (load("res://enemies/%s/%s.tscn" % [kind, kind]) as PackedScene).instantiate()
	e.position = Vector2(900, 960)
	e.notice_range = Vector2.ZERO
	e.patrol_speed = 0.0
	e.alert_time = 99.0
	current_scene.get_node("Enemies").add_child(e)
	e.health.max_health = health
	e.health.restore()
	p.global_position = Vector2(900 - gap, 960)
	await ticks(2)


func mash(limit: int) -> Array[int]:
	var hits: Array[int] = []
	var last: int = e.health.current
	for i in limit:
		if i % 3 == 0: Input.action_press("light_attack")
		else: Input.action_release("light_attack")
		await physics_frame
		if e.health.current != last:
			hits.append(last - e.health.current)
			last = e.health.current
		if hits.size() == 5: break
	release()
	return hits


func run() -> void:
	await fight("undead_warrior", 100)
	var hits: Array[int] = await mash(120)
	check("flurry of five", hits == [7, 7, 7, 7, 15], str(hits))
	check("the finisher staggers", e._state == ST.STAGGERED, "ok")
	var reached: Array[bool] = []
	for path: String in [DAGGERS, "res://weapons/khopesh/khopesh.tres"]:
		await fight("undead_warrior", 155)
		p.combat.equip(load(path))
		await tap("light_attack")
		await ticks(20)
		reached.append(e.health.current < 500)
	check("shorter reach than the khopesh", reached == [false, true], str(reached))

	for kind: String in ["undead_warrior", "scarab_swarm"]:
		var lost: int = 0
		var landed: int = 0
		for gap in range(80, 130, 10):
			await fight(kind, gap)
			if (await mash(120)).size() == 5: landed += 1
			lost += 100 - p.health.current
		check("%s: the flurry never steps into it" % kind, lost == 0 and landed == 5, "lost %d, %d of 5 landed" % [lost, landed])
		lost = 0
		var lunges: Array[int] = []
		for gap in range(70, 260, 15):
			await fight(kind, gap)
			await tap("heavy_attack")
			await ticks(45)
			lost += 100 - p.health.current if gap >= 85 else 0
			if e.health.current == 482: lunges.append(gap)
		check("%s: the lunge closes in without touching" % kind, lost == 0 and lunges.size() >= 8 and lunges[-1] >= 190, "lost %d, lands from %s" % [lost, lunges])

	await fight("undead_warrior", 700)
	var from: float = p.position.x
	await tap("heavy_attack")
	await ticks(45)
	check("lunge distance", absf(p.position.x - from - 90) < 12, "%.0f" % (p.position.x - from))
	await fight("undead_warrior", 700)
	p.global_position = Vector2(1340, 780)
	Input.action_press("move_left")
	await ticks(2)
	release()
	await ticks(8)
	from = p.position.x
	await tap("heavy_attack")
	await ticks(45)
	check("a lunge off a ledge is not a leap", p.position.x > 1300 - 160, "from %.0f to %.0f" % [from, p.position.x])

	var stabs: Array[int] = []
	for k in range(4, 48, 2):
		await fight("scarab_swarm", 300)
		Input.action_press("jump")
		await ticks(3)
		e.global_position.x = 600
		await ticks(k - 3)
		Input.action_press("move_down")
		await tap("light_attack")
		await ticks(50 - k)
		release()
		if e.health.current == 492: stabs.append(k)
	check("down stab has a fair window in a jump", stabs.size() >= 4, "press ticks after jumping: %s" % [stabs])

	await fight("undead_warrior", 700)
	await tap("light_attack")
	await ticks(8)
	await tap("dodge")
	await ticks(2)
	check("a cut can be dodged out of quickly", p.is_dodging(), "ok")

	# Every attack shows its slash exactly while it can hit
	await fight("undead_warrior", 700)
	var v: PlayerVisual = p.get_node("Visual")
	var starts: Dictionary = {4: 1, 5: 1, 6: 2, 7: 3}
	var seen: Dictionary = {}
	var wrong: String = ""
	for i in 160:
		if i % 4 == 0: Input.action_press("heavy_attack" if seen.has(6) else "light_attack")
		await physics_frame
		await process_frame
		release()
		if not p.is_attacking(): continue
		var f: Vector2i = v.frame_coords
		seen[f.y] = true
		var first: int = starts.get(f.y, 99)
		if (f.x >= first and f.x < first + 2) != (p.combat.get_phase() == PlayerCombat.Phase.ACTIVE): wrong = str(f)
	check("slashes match the moments that hurt", wrong == "" and seen.keys() == [4, 5, 6, 7], "%s %s" % [wrong, seen.keys()])
